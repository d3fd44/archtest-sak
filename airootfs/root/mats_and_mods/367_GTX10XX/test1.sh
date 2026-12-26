#!/bin/bash
#############################################################################
# Copyright (c) 2017 NVIDIA Corporation.  All rights reserved.              #
#                                                                           #
# NVIDIA Corporation and its licensors retain all intellectual property     #
# and proprietary rights in and to this software, related documentation     #
# and any modifications thereto.  Any use, reproduction, disclosure or      #
# distribution of this software and related documentation without an        #
# express license agreement from NVIDIA Corporation is strictly prohibited. #
#############################################################################
#
# File: test.sh, script written by Wayne Zhu, GPU TE, NVIDIA
#   *A unified tool to run test
#
# Revision History: 
#
# v1.51 (05/25/2018)  
#   *Added run on error and group.log features
#   *Added percentage progress feature 
#
# v1.50 (10/22/2017)  
#   *Updated DL LED test function to make the test stable 
#   *Updated the error code definition 
#
# v1.49 (09/21/2017)  
#   *Added nvflash_mfg for S/N reading 
#   *Added LED test with deep learning 
#
# v1.48 (05/04/2017)  
#   *Added mle file feature 
#
# v1.47 (05/03/2017)  
#   *Added check mode 
#
# v1.46 (02/22/2017)  
#   *Added multiple boards flashing feature for station mode 
#
# v1.45 (02/04/2017)  
#   *Added non-VGA graphic board support for station mode 
#
# v1.44 (12/09/2016)  
#   *Added led check feature
#
# v1.43 (09/30/2016)  
#   *Added -no_sn argument
#
# v1.42 (06/08/2016)  
#   *Fixed S/N input format check error for flash
#
# v1.41 (05/27/2016)  
#   *Added jso/log file backup feature 
#
# v1.40 (05/25/2016)  
#   *Added "-s, --station" for station running mode
#   *Added configuration file test.cfg
#
# v1.3 (06/26/2015)  
#   *Added "-a, --auto" for auto-running
#   *Added "-h, --help" to show help
#   *Added "-v, --version" to show version information
#
# v1.2 (06/05/2015)  
#   *Added "-t, --time" to show test time
#
# v1.1 (05/26/2015)  
#   *Fixed HDMI option amount error
#
# v1.0 (05/21/2015)  
#   *Initial release
#
scriptrevision="v1.51-ENG (05/09/2018)"

function printRevision(){
    echo -e "$0, $scriptrevision, a unified tool to run test.\n"
}

function printUsage(){
    printRevision
    echo -e "Usage: $0 running_mode argument [-a] [-t]\n"
    echo -e "  -i, --item\t\titem running mode\n"
    echo -e "  -s, --station\t\tstation running mode\n"
    echo -e "  -c, --check\t\tcheck mode\n"
    echo -e "  -a, --auto\t\tauto-running for item mode\n"
    echo -e "  -t, --time\t\tshow test time\n"
    echo -e "  -h, --help\t\tshow this help and exit\n"
    echo -e "  -v, --version\t\tprint version information and exit\n"
    echo -e "Example: \n"
    echo -e "Item mode:\t$0 -i hdmi -a\n"
    echo -e "Station mode:\t$0 -s station1\n"
    echo -e "Check mode:\t$0 -c p6666sku88\n"
}

function disablePowerSave() {
    echo -ne '\033[9;0]\033[14;0]' > /dev/console
}

function checkFileExist() {
    [ ! -f $1 ] && echo -e "Can't find the file $1!\n" && exit 1 || :
}

function checkFolderExist() {
    [ ! -d $1 ] && echo -e "Can't find the folder $1!\n" && exit 1
}

function checkConfig() {
    [ `grep "\"$2\"" $1 -c` -eq 0 ] && echo -e "Can't parse $2 in $1!\n" && exit 1 || :
}

function cleanFile() {
    find $2 -type f ! -name CT.log -name "$1" -delete
}

function headMsg() {
    echo -e "\n####################################\n\nRunning $1...\n\n####################################"
    echo "Press any key to continue..."
    read -sn1
}

#check unexpected pattern in file
function checkBadPattern() {
    BADPATTERN=(
    "exit\$?" 
    ";;"
    "=;"
)
    for i in ${BADPATTERN[@]}; do
        [ `grep "$i" $1 -c` -ne 0 ] && { echo -e "\nFound unexpected pattern \"$i\" in $1!\n"; grep -n "$i" $1; echo "";  exit 1; }
    done
}

function changeFileToUnixFormat() {
    grep -q $'\r' $1 && sed -i 's/\r//g' $1
}

function scanBarcode(){
    #stty echo
    local barcode
    clear
    tput cup 12
    echo -en "\nPlease scan the DUT S/N: "
    read -n13 BARCODE[0]
        
    [ -z "$(echo ${BARCODE[0]} | grep "^[0-9]\{13\}$")" ] && echo -e "Wrong board S/N format!"
    while [ -z "$(echo ${BARCODE[0]} | grep "^[0-9]\{13\}$")" ]; do
           echo -en "\nPlease scan the DUT S/N again: "
           read BARCODE[0]
    done
}

function runItemTest() {
    #$1 is the test option, $2 is the test cmd line
    local savepath=`pwd`
    local semicoloncount=`echo "$2" | grep \; -o | grep \; -c` 
    local subcmdline
    local exefile
    local i
    local j

    [[ $auto_run -eq 0 ]] && headMsg $1 || echo -e "\nRunning $1 ...\n"

    for((i=0;i<=$semicoloncount;i++)); do
        j=`expr $i + 1`
        subcmdline=`echo $2 | cut -f$j -d';'`
        exefile=`echo "$subcmdline" | cut -f1 -d' ' | cut -f2 -d'/'`

        #check if need to change path 
        if [ `echo $subcmdline | cut -f1 -d' ' | grep "./" -c` -eq 1 ]; then
            if [ ! -f $exefile ]; then
                [[ `find -type f -maxdepth 2 -name "$exefile" | sort | head -n1` != "./$exefile" ]] && cd `find -type f -maxdepth 2 -name "$exefile" | sort | head -n1 | cut -f2 -d'/'`
            fi
        fi

        #parse .csv file
        if [ `echo $subcmdline | grep "\-\-wrobd" -c` -gt 0 ] && [ $no_sn -eq 0 ]; then
            csvfile=${subcmdline// /}
            csvfile=`echo $csvfile | awk -F "wrobd" '{print $2}' | awk -F "--" '{print $1}'`
            checkFileExist $csvfile
            [ `grep "BoardSerialNumber," $csvfile -o | grep "BoardSerialNumber," -c` -ne 1 ] && echo -e "Wrong format of $csvfile!" && exit 1
            scanBarcode
    
            #revise csv file with new s/n
            [ `grep "BoardSerialNumber," $csvfile -c` -ne 1 ] && echo -e "Wrong format of the $csvfile!" && exit 1
            sed -i "s/BoardSerialNumber,.*/BoardSerialNumber,${BARCODE[0]}/g" $csvfile
            [ `grep ${BARCODE[0]} $csvfile -c` -ne 1 ] && echo -e "Failed on writing S/N into the $csvfile!" && exit 1
        fi

        #run sub-command line
        eval $subcmdline
    done
    cd $savepath
}

function parseGPUList() {
    local gpulist
    local readsntool
    local gpudid
    local gpucount
    local i
    local j

    [ $(grep "^$2_GPULIST=" $1 -o | grep "^$2_GPULIST=" -c) -ne 1 ] && { echo -e "Can't find or duplicated $2_GPULIST in $1!\n"; exit 1; }
    gpucount=$(grep "^$2_GPULIST=" $1 | grep \" -o | grep \" -c)
    gpucount=$(expr $gpucount / 2)
    [ $gpucount -gt 4 ] && { echo -e "Wrong format of $2_GPULIST in $1!\n"; exit 1; }
    for ((i=0;i<$gpucount;i++)); do
        j=$(expr 2 \* $i + 2)
        GPULIST[i]=$(grep "^$2_GPULIST=" $1 | cut -f$j -d'"')
        [[ $no_sn -eq 1 ]] && SNLIST[i]="NO_SN"
    done

    #check dut, get did list and check duplication
    for i in ${!GPULIST[@]}; do
        [[ ( $i -eq 0 && $(lspci -mm | grep -i nvidia | grep ${GPULIST[i]} -c) -ne 1) ]] && { echo -e "Can't detect GPU$i, ${GPULIST[i]} which is near to the CPU of the system!\n"; exit 1; }
        [[ $(lspci -mm | grep -i nvidia | grep ${GPULIST[i]} -c) -ne 1 ]] && { echo -e "Can't detect GPU$i, ${GPULIST[i]} of the system!\n"; exit 1; }
        
        [[ $no_did -eq 1 ]] && continue

        #get did list and check duplication
        gpudid[i]=$(lspci -mm -n -s ${GPULIST[i]} | cut -f6 -d'"')
        if [ $i -gt 0 ]; then
            j=$(expr $i - 1)
            [ ${gpudid[i]} != ${gpudid[j]} ] &&  { echo -e "Different GPU Device ID, please check the DUT or GPULIST setting in $1!\nGPU$j DID: 0x${gpudid[j]}\nGPU$i DID: 0x${gpudid[i]}\n"; exit 1; }
        fi
    done

    #get dut s/n and check duplication
    if [ $no_sn -eq 0 ]; then
        if [ -n "$(find -type f -maxdepth 2 -name "nvflash_mfg" | sort | head -n1)" ]; then
            readsntool="nvflash_mfg"
        else
            if [ -n "$(find -type f -maxdepth 2 -name "iromflsh_eng" | sort | head -n1)" ]; then
                readsntool="iromflsh_eng"
            else
                echo -e "Can't find nvflash_mfg or iromflsh_eng which is used to read out the DUT S/N!\n" 
                exit 1
            fi
        fi
        readsntool=$(find -type f -maxdepth 2 -name "$readsntool" | sort | head -n1)
        [ $(echo $readsntool | grep "/" -o | grep "/" -c) -gt 1  ] && readsntool=${readsntool/.\//}
    
        for i in ${!GPULIST[@]}; do
            if [ -n $(echo ${readsntool} | grep "nvflash_mfg") ]; then
                SNLIST[i]=$(eval "$readsntool --rdobd -B ${GPULIST[i]}" | grep "BoardSerialNumber:" | awk '{print $2}')
            else
                SNLIST[i]=$(eval "$readsntool -o -B ${GPULIST[i]}" | grep "BoardSerialNumber:" | awk '{print $2}')
            fi
            [[ (-z ${SNLIST[i]} || -z "$(echo ${SNLIST[i]} | grep "^[0-9]\{13\}$")") ]] && { echo -e "Wrong format of GPU$i S/N!\nGPU$i: ${SNLIST[i]}\n"; exit 1; } 
            if [ $i -gt 0 ]; then
                j=$(expr $i - 1)
                [ ${SNLIST[i]} = ${SNLIST[j]} ] &&  { echo -e "Found duplicated S/N of GPU$j and GPU$i, the S/N: ${SNLIST[i]}!\n"; exit 1; }
            fi
        done
    fi
}

function runTest() {
    local testmode=$1
    local testcmd=$2
    local gpu="$3"
    local i="$4"

    checkFolderExist mods0
    
    case $testmode in
        "common")
            cd mods0
            eval "$testcmd" &
            cd ..
            ;;
        "sequential")
            [ ! -d "mods$i" ] && cp -rf  mods0 mods$i
            cd mods$i
            eval "$testcmd" &
            cd ..
            ;;
        "parallel")
            [ ! -d "mods$i" ] && cp -rf  mods0 mods$i
            cd mods$i
            eval "$testcmd" &
            cd ..
            ;;
        "switched")
            [ ! -d "mods$i" ] && cp -rf  mods0 mods$i
            cd mods$i
            eval "$testcmd" &
            cd ..
            ;;
        *) 
            echo -e "Wrong test mode $testmode!\n"
            exit 1
            ;;
    esac
}

function displayline() {
    local consoleColumn=`tput cols`
    local position2=`expr $consoleColumn - 17`

    case $2 in
        "RUNNING")
            tput bold; printf " %-15s" "$1";tput setab 4; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            #tput bold; printf " %-15s" "$4";tput setab 4; tput setaf 7; printf "%-${position2}s" " $2 $3 $6"; tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$4";tput setab 4; tput setaf 7; printf "%-${position2}s" " $2 $3"; tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$6";tput setab 4; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            ;;
        "PENDING")
            tput bold; printf " %-15s" "$1"; tput smso; printf "%-${position2}s"; tput rmso; tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$4"; tput smso; printf "%-${position2}s" " $2"; tput rmso; tput sgr0; printf "\n"
            tput bold; printf " %-15s"; tput smso; printf "%-${position2}s"; tput rmso; tput sgr0; printf "\n"
            ;;
        "PASS")
            tput bold; printf " %-15s" "$1"; tput setab 2; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$4"; tput setab 2; tput setaf 7; printf "%-${position2}s" " $2"; tput sgr0; printf "\n"
            tput bold; printf " %-15s"; tput setab 2; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            ;;
        "FAIL")
            tput bold; printf " %-15s" "$1"; tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"

            #if run_on_error is enabled, just show FAIL only
            if [[ $run_on_error -eq 1 && ${ALLFINISHED[0]} -eq 1 ]]; then
                tput bold; printf " %-15s" "$4"; tput setab 1; tput setaf 7; printf "%-${position2}s" " $2"; tput sgr0; printf "\n"
            else
                tput bold; printf " %-15s" "$4"; tput setab 1; tput setaf 7; printf "%-${position2}s" " $2, $3, $5"; tput sgr0; printf "\n"
            fi

            #tput bold; tput setaf 1; printf " %-15s" "$5"; tput setab 1; tput setaf 7; tput bold; printf "%-${position2}s";tput sgr0; printf "\n"
            tput bold; printf " %-15s"; tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            ;;
        "TIMEOUT")
            tput bold; printf " %-15s" "$1"; tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$4"; tput setab 1; tput setaf 7; printf "%-${position2}s" " $2, $3"; tput sgr0; printf "\n"
            #tput bold; tput setaf 1; printf " %-15s" "$5"; tput setab 1; tput setaf 7; tput bold; printf "%-${position2}s";tput sgr0; printf "\n"
            tput bold; printf " %-15s"; tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            ;;
        *)
            tput bold; printf " %-15s" "$1"; tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            tput bold; printf " %-15s" "$4"; tput setab 1; tput setaf 7; printf "%-${position2}s" " $2"; tput sgr0; printf "\n"
            tput bold; printf " %-15s";tput setab 1; tput setaf 7; printf "%-${position2}s";tput sgr0; printf "\n"
            ;;
    esac
}

function createOutlineLog() {
    local logmode=$1
    local gpuindex=$2
    [[ "$logmode" == "TIMEOUT" ]] && { ERRORCODE[${gpuindex}]="TIMEOUT"; echo -e "DUT${gpuindex}, S/N: ${SNLIST[$gpuindex]}, Fail, ${RUNNINGITEM[${gpuindex}]}, Error Code = ${STATUSLIST[${gpuindex}]}" >> ${SCRIPTPATH[0]}/result.log; }
    if [ "$logmode" == "FAIL" ]; then
        echo -en "DUT$gpuindex, S/N: ${SNLIST[${gpuindex}]}, Fail, ${RUNNINGITEM[$gpuindex]}, " >> ${SCRIPTPATH[0]}/result.log
        if [ `grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" -c` -gt 0 ]; then
            ERRORCODE[${gpuindex}]=$(grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" | tail -n1 | awk '{print $4}')
            grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" | tail -n1 >> ${SCRIPTPATH[0]}/result.log
        else
            ERRORCODE[${gpuindex}]="NONE"
            echo -e "Error Code = NONE" >> ${SCRIPTPATH[0]}/result.log
        fi
    fi
    [[ "$logmode" == "PASS" ]] && echo -e "DUT$gpuindex, S/N: ${SNLIST[$gpuindex]}, Pass, Error Code = 0" >> ${SCRIPTPATH[0]}/result.log
}

function createGroupLog() {
    local logmode=$1
    local gpuindex=$2
    [[ "$logmode" == "TIMEOUT" ]] && { ERRORCODE[${gpuindex}]="TIMEOUT"; echo -e "DUT${gpuindex}, S/N: ${SNLIST[$gpuindex]}, Fail, ${RUNNINGITEM[${gpuindex}]}, Error Code = ${STATUSLIST[${gpuindex}]}" >> ${SCRIPTPATH[0]}/group.log; }
    if [ "$logmode" == "FAIL" ]; then
        echo -en "DUT$gpuindex, S/N: ${SNLIST[${gpuindex}]}, Fail, ${RUNNINGITEM[$gpuindex]}, " >> ${SCRIPTPATH[0]}/group.log
        if [ `grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" -c` -gt 0 ]; then
            ERRORCODE[${gpuindex}]=$(grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" | tail -n1 | awk '{print $4}')
            grep -v "Error Code = 000000000000 (ok)" ${SCRIPTPATH[0]}/$gpuindex.log | grep "Error Code =" | tail -n1 >> ${SCRIPTPATH[0]}/group.log
        else
            ERRORCODE[${gpuindex}]="NONE"
            echo -e "Error Code = NONE" >> ${SCRIPTPATH[0]}/group.log
        fi
    fi
    [[ "$logmode" == "PENDING" ]] && echo -e "DUT$gpuindex, S/N: ${SNLIST[$gpuindex]}, Pass, ${RUNNINGITEM[${gpuindex}]}, Error Code = 0" >> ${SCRIPTPATH[0]}/group.log
    [[ "$logmode" == "PASS" ]] && echo -e "DUT$gpuindex, S/N: ${SNLIST[$gpuindex]}, Pass, ${RUNNINGITEM[${gpuindex}]}, Error Code = 0" >> ${SCRIPTPATH[0]}/group.log
}

function createLog()
{
    [ ! -f $1 ] && tee $1 || tee -a $1
}

function handleJsoLog()
{
    [[ -f $1.log ]] && { cat $1.log >> 0.log; cat $1.log >> 1.log; rm -f $1.log; }
    [[ -f $1.jso ]] && { cat $1.jso >> 0.jso; cat $1.jso >> 1.jso; rm -f $1.jso; }
    [[ -f $1.mle ]] && { cat $1.mle >> 0.mle; cat $1.mle >> 1.mle; rm -f $1.mle; }
}

function checkLockFile()
{
    local macadress=$(/sbin/ifconfig eth0 | awk '/HWaddr/{ print $5 }' | tr "a-f" "A-F")
    if [ -f $2'/'$1 ]; then
        [ `grep "$macadress" $2'/'$1 -c` -eq 1 ] && return 0
        echo -e "\nDevice is being locked, please wait...\n"
        while true; do
            sleep 1
            [ -f $2'/'$1 ] && continue
            echo $macadress > $2'/'$1
            break
        done
    else
        echo $macadress > $2'/'$1
    fi
}

function percentage()
{
    local divident=$1
    local divisor=$2
    local result=$3
    if [ $divident -lt $divisor ]; then
        result=$(tail -c 5 <<< $((${divident}0000/${divisor})))
        if [[ $result -ge 10 ]]; then
            result=${result:0:-2}.${result: -2}
            [ $(echo $result | grep "^\." -c) -eq 1 ] && result='0'$result'%' || result=$result'%'
        else
            result="0%"
        fi
    else
        result="100%"
    fi
    echo $result
}

function displayPass()
{
    local green=$(tput setab 2; tput setaf 7; tput bold)
    local default=$(tput sgr0)
    echo
    echo -e "$green                                           $default"
    echo -e "$green #######      ####      ######     ######  $default"
    echo -e "$green ########    ######    ########   ######## $default"
    echo -e "$green ##    ##   ##    ##   ##     #   ##     # $default"
    echo -e "$green ##    ##   ##    ##    ###        ###     $default"
    echo -e "$green ########   ########     ####       ####   $default"
    echo -e "$green #######    ########       ###        ###  $default"
    echo -e "$green ##         ##    ##   #     ##   #     ## $default"
    echo -e "$green ##         ##    ##   ########   ######## $default"
    echo -e "$green ##         ##    ##    ######     ######  $default"
    echo -e "$green                                           $default"
    echo
}

function displayFail()
{
    local red=$(tput setab 1; tput setaf 7; tput bold;)
    local default=$(tput sgr0)
    echo
    echo -e "$red                                           $default"
    echo -e "$red #######      ####     ########   ###      $default"
    echo -e "$red #######     ######    ########   ###      $default"
    echo -e "$red ##         ##    ##      ##      ###      $default"
    echo -e "$red ##         ##    ##      ##      ###      $default"
    echo -e "$red #######    ########      ##      ###      $default"
    echo -e "$red #######    ########      ##      ###      $default"
    echo -e "$red ##         ##    ##      ##      ###      $default"
    echo -e "$red ##         ##    ##   ########   ######## $default"
    echo -e "$red ##         ##    ##   ########   ######## $default"
    echo -e "$red                                           $default"
    echo
}

function gstatus
{
    local i

    [ ${ALLFINISHED[0]} == "0" ] && echo -e "${TESTSTATION[0]} Testing In Progress"
    [ ${ALLFINISHED[0]} == "1" ] && echo -e "${TESTSTATION[0]} Testing Completed"
    echo -e "-----------------------------\n"
    for (( i=${#NAMELIST[@]}-1 ; i>=0 ; i-- )); do
    #for (( i=0 ; i<${#NAMELIST[@]} ; i++ )); do
        displayline "${NAMELIST[i]}" "${STATUSLIST[i]}" "${RUNNINGITEM[i]}" "${SNLIST[i]}" "${ERRORCODE[i]}" "${RUNNINGPERCENTAGE[i]}"
        echo -en "\n\n"
    done
}

# This function is called whenever the test status of a GPU changes
function ppstatus()
{
    local i
    for i in ${!GPULIST[@]}; do
        echo -e -n "${NAMELIST[$i]}: ${STATUSLIST[$i]}\t"
    done
    echo

    clear
    gstatus
    nlines="`tput lines`"
    tput cup $nlines
}

function reset_lists()
{
    for i in ${!GPULIST[@]}; do
        NAMELIST[i]="DUT: $i"
        PIDLIST[i]="-1"
        STATUSLIST[i]="PENDING"
        if [ ${#GPULIST[@]} -gt 1 ]; then
            echo -e "DUT${i} (${GPULIST[i]}) of ${#GPULIST[@]} DUTs [${GPULIST[@]}] parallel test\n" > ${i}.log
        else
            echo -e "DUT${i} (${GPULIST[i]}) of ${#GPULIST[@]} DUT [${GPULIST[@]}] test\n" > ${i}.log
        fi
    done
}

# Usage: cleanup PID
# Terminates the specified PID and all its child processes
function cleanup()
{
    #kill all child processes
    kill -9 `pstree -p $1 | grep "([0-9]*)" -o | tr -d '()'` 2> /dev/null
    sleep 5
}

# Terminates all processes in the same process group
# Used to kill all background processes spawned by the script
function terminate_all()
{
    trap '' SIGHUP SIGINT SIGTERM
    stty echo
    echo -e "\nExiting the script..."
    kill -SIGTERM 0
    sleep 5
    kill -SIGKILL 0
}

#
# Usage: monitor MESSAGE TIMEOUT_SEC
#
# Checks all running subprocesses for completion. The processes are specified
# in the global variable PIDLIST. If the process has completed or timed out,
# update STATUSLIST with the result.
#
# The contents of STATUSLIST are printed via ppstatus at the beginning and
# whenever its contents are updated.
# 
function monitor()
{
    local testtimeout=$1
    local testtime=$2
    local starttime=`date +%s`
    local runningtime=0
    local i
    local j
    local currenttestnumber=$3

    ppstatus
    while true; do
        local running=0
        for i in ${!PIDLIST[@]}; do
            local pid=${PIDLIST[$i]}
            if [ $pid -eq -1 ]; then
                continue
            fi

            # Check Timeout
            local waittime=`date +%s`
            runningtime=$(($waittime - $starttime))
            RUNNINGPERCENTAGE[$i]=$(percentage $runningtime $testtime)
            ppstatus

            if (($runningtime > $testtimeout)); then
                PIDLIST[$i]=-1
                STATUSLIST[$i]="TIMEOUT"
                handleJsoLog "common"
                createOutlineLog "${STATUSLIST[$i]}" "$i"
                createGroupLog "${STATUSLIST[$i]}" "$i"
                cleanup $pid
                ppstatus
                continue
            fi

            # Check Done
            if ! kill -0 $pid 2> /dev/null; then
                wait $pid
                local rc=$?

                PIDLIST[$i]=-1
                if [ $rc -eq 0 ]; then
                    STATUSLIST[$i]="PENDING"
                    createGroupLog "${STATUSLIST[$i]}" "$i"
                else
                    STATUSLIST[$i]="FAIL"
                    handleJsoLog "common"
                    createOutlineLog "${STATUSLIST[$i]}" "$i"
                    createGroupLog "${STATUSLIST[$i]}" "$i"
                    
                    #check all status
                    for j in ${!STATUSLIST[@]}; do
                        [[ (${STATUSLIST[j]} == "PENDING" || ${STATUSLIST[j]} == "RUNNING") ]] && break
                        if [ $run_on_error -eq 1 ]; then
                            [[ $currenttestnumber -eq $(expr ${#TESTITEM[@]} - 1) && ${#STATUSLIST[@]} -gt 1 && $j -eq $(expr ${#STATUSLIST[@]} - 1) ]] && ALLFAIL[0]=1
                        else
                            [[ ${#STATUSLIST[@]} -gt 1 && $j -eq $(expr ${#STATUSLIST[@]} - 1) ]] && ALLFAIL[0]=1
                        fi
                    done
                fi
                ppstatus
                continue
            fi
            ((running++))
        done

        if [ $running -eq 0 ]; then
            break
        fi

        sleep 0.75
    done
}

#the function is used to check led by mcu and light sensor
function chkled() {
    #$1 is the configuration file, $2 is the log file
    local chkledconfigfile=$1
    local chkledserialport
    local chkledtesttime
    local chkledmaxfailcount
    local chkledlogfile

    #check options
    CHKLEDOPTION=('SerialPort' 'TestTime' 'MaxFailCount' 'CheckLedLogFile')
    for i in ${!CHKLEDOPTION[@]}; do
        [ `grep -i "^${CHKLEDOPTION[i]}=" $chkledconfigfile -o | grep -i "^${CHKLEDOPTION[i]}=" -c` -gt 1 ]  && echo -e "Wrong ${CHKLEDOPTION[i]} setting for check led test in $chkledconfigfile!\n" && exit 1
        [ `grep -i "^${CHKLEDOPTION[i]}=" $chkledconfigfile -o | grep -i "^${CHKLEDOPTION[i]}=" -c` -ne 1 ]  && echo -e "Can't find ${CHKLEDOPTION[i]} setting for check led test in $chkledconfigfile!\n" && exit 1
    done

    #parse chkled options
    chkledserialport=`grep -i "${CHKLEDOPTION[0]}=" $chkledconfigfile | cut -f2 -d'='`
    [[ (-z $chkledserialport || -z `echo $chkledserialport | grep "^tty\(\(USB\)\|\(S\)\)[0-9]$"`) ]] && echo -e "Wrong ${CHKLEDOPTION[0]} setting for check led test in $chkledconfigfile!\n" && exit 1

    chkledtesttime=`grep -i "${CHKLEDOPTION[1]}=" $chkledconfigfile | cut -f2 -d'='`
    [[ -n "$(echo $chkledtesttime)" ]] && [[ -z "$(echo $chkledtesttime | grep -E "^([1-9]|[1-9][0-9]|[1-9][0-9][0-9]|[1-9][0-9][0-9][0-9])$")" ]] && echo -e "Wrong ${CHKLEDOPTION[1]} setting for check led test in $chkledconfigfile!\n" && exit 1
    #set test time to 5s by default
    [[ -z "$(echo $chkledtesttime)" ]] && chkledtesttime=5

    chkledmaxfailcount=`grep -i "${CHKLEDOPTION[2]}=" $chkledconfigfile | cut -f2 -d'='`
    [[ -n "$(echo $chkledmaxfailcount)" ]] && [[ -z "$(echo $chkledmaxfailcount | grep -E "^([1-9]|[1-9][0-9]|[1-9][0-9][0-9]|[1-9][0-9][0-9][0-9])$")" ]] && echo -e "Wrong ${CHKLEDOPTION[2]} setting for check led test in $chkledconfigfile!\n" && exit 1
    #set max failure count to 1 by default
    [[ -z "$(echo $chkledmaxfailcount)" ]] && chkledmaxfailcount=1

    chkledlogfile=`grep -i "${CHKLEDOPTION[3]}=" $chkledconfigfile | cut -f2 -d'='`
    #set log to mods.log by default
    [[ -z "$(echo $chkledlogfile)" ]] && chkledlogfile=mods.log

    #get the proper full path log 
    if [ ! -f $chkledlogfile ]; then
        [[ `find -type f -name "$chkledlogfile" | grep "$chkledlogfile" -c` -eq 1 ]] && chkledlogfile=`find -type f -name "$chkledlogfile" | grep "$chkledlogfile"`
    fi

    #check serial device
    [[ ! -e "/dev/${chkledserialport}" ]] && echo -e "The /dev/${chkledserialport} device does not exist!\n"  && exit 1 
    chkledserialport="/dev/${chkledserialport}"

    #set serial port
    stty -F $chkledserialport 9600 -icanon  > /dev/null 2>&1
    [[ $? -ne 0 ]] && echo -e "Can not set $chkledserialport!\n" && exit 1

    #testing
    local chkledfailcount=0
    local chkledstarttime=`date +%s`
    local char

    echo -e "\nNOTE:\nIf the test hangs up, please check whether the $chkledserialport setting is right or not!\n" | createLog $chkledlogfile
    echo "Start to check led on $chkledserialport for ${chkledtesttime}s" | createLog $chkledlogfile
    echo -e "Reading $chkledserialport..." | createLog $chkledlogfile
    while read -n1 char; do
        echo -n "${char}" | createLog $chkledlogfile
        [[ ("$char" != "#" && "$char" != "?") ]] && { echo -e "\nWrong status of the light sensor!\n" | createLog $chkledlogfile; displayFail | createLog $chkledlogfile; exit 1; }
        [[ "$char" == "?" ]] && ((chkledfailcount++))
        [[ (($chkledfailcount -eq  $chkledmaxfailcount) && ("$char" == "?")) ]] && { echo -e "\nError Code = 000000998001 (the LED is not lighted for $chkledmaxfailcount times failure)\n" | createLog $chkledlogfile; displayFail | createLog $chkledlogfile; exit 1; }
        [[ (("$char" == "?") && ("$(expr `date +%s` - $chkledstarttime)" -gt $chkledtesttime)) ]] && { echo -e "\nError Code = 000000998002 (the LED is not lighted for $chkledfailcount times in $chkledtesttime seconds)\n" | createLog $chkledlogfile; displayFail | createLog $chkledlogfile; exit 1; } 
        [[ (("$char" == "#") && ("$(expr `date +%s` - $chkledstarttime)" -gt $chkledtesttime)) ]] && { echo -e "\nError Code = 000000000000 (ok), the LED is lighted!\n" | createLog $chkledlogfile; displayPass | createLog $chkledlogfile; break; } 
    done < $chkledserialport
}

#the function is used to check led by deep learning
function chkled_dl() {
    #$1 is the configuration file, $2 is the log file
    local dl_chkledconfigfile=$1
    local dl_cmdline
    local dl_subcmdline
    local dl_subcmdline_count
    local i
    local j
    local dl_ledstatus=ON
    local dl_start_time
    local dl_running_time
    local dl_timeout=40
    local dl_testlogfile

    #check options
    DL_OPTION=('DL_WindowSharePath' 'User' 'Password' 'DL_ControlFile' 'dl_logfile' 'DL_TestChannel' 'DL_LocalMountPath' 'dl_cmd_line')
    for i in ${!DL_OPTION[@]}; do
        [ $(grep -i "^${DL_OPTION[i]}=" $dl_chkledconfigfile -o | grep -i "^${DL_OPTION[i]}=" -c) -gt 1 ]  && echo -e "Wrong ${DL_OPTION[i]} setting for check led test in $dl_chkledconfigfile!\n" && exit 1
        [ $(grep -i "^${DL_OPTION[i]}=" $dl_chkledconfigfile -o | grep -i "^${DL_OPTION[i]}=" -c) -ne 1 ]  && echo -e "Can't find ${DL_OPTION[i]} setting for check led test in $dl_chkledconfigfile!\n" && exit 1
    done

    #parse options
    dl_windowsharepath="$(grep -i "^${DL_OPTION[0]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [[ (-z "$dl_windowsharepath" || -z `echo $dl_windowsharepath | grep "^//[1-9]"`) ]] && { echo -e "Wrong ${DL_OPTION[0]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    user="$(grep -i "^${DL_OPTION[1]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$user" ] && { echo -e "Wrong ${DL_OPTION[1]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    password="$(grep -i "^${DL_OPTION[2]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$password" ] && { echo -e "Wrong ${DL_OPTION[2]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    dl_controlfile="$(grep -i "^${DL_OPTION[3]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$dl_controlfile" ] && { echo -e "Wrong ${DL_OPTION[3]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    dl_logfile="$(grep -i "^${DL_OPTION[4]}=" $dl_chkledconfigfile | cut -f2 -d'=')" 
    [ -z "$dl_logfile" ] && { echo -e "Wrong ${DL_OPTION[4]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    dl_testchannel="$(grep -i "^${DL_OPTION[5]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$dl_testchannel" ] && { echo -e "Wrong ${DL_OPTION[5]} setting in $dl_chkledconfigfile!\n"; exit 1; }
    
    dl_localmountpath="$(grep -i "^${DL_OPTION[6]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$dl_localmountpath" ] && { echo -e "Wrong ${DL_OPTION[6]} setting in $dl_chkledconfigfile!\n"; exit 1; }

    dl_cmdline="$(grep -i "${DL_OPTION[7]}=" $dl_chkledconfigfile | cut -f2 -d'=')"
    [ -z "$dl_cmdline" ] && { echo -e "Wrong ${DL_OPTION[7]} setting in $dl_chkledconfigfile!\n"; exit 1; }

    #mount windows share
    if [ -z "$(mount | grep "$dl_windowsharepath")" ]; then
        mkdir -p $dl_localmountpath
        mount -t cifs -o user=$user,password=$password $dl_windowsharepath $dl_localmountpath || exit $?
        [ -z "$(mount | grep "$dl_windowsharepath")" ] && { echo -e "Can't mount $dl_windowsharepath!\n"; exit 1; }
    fi

    #check device is busy or not
    checkLockFile "dl_lock" "$dl_localmountpath"

    #check DL_ControlFile
    [ ! -f $dl_localmountpath'/logo_dl_learning/'$dl_controlfile ] && { echo -e "Can't find $dl_controlfile in $dl_windowsharepath/logo_dl_learning/!\n"; cleanFile "dl_lock" "$dl_localmountpath"; exit 1; }

    #check the teststatus setting
    [ "$(grep "^TestStatus=" $dl_localmountpath'/logo_dl_learning/'$dl_controlfile -o | grep "^TestStatus=" -c)" -ne 1 ] && { echo -e "$dl_controlfile is corrupted, \"TestStatus\" setting is wrong!\n"; cleanFile "dl_lock" "$dl_localmountpath"; exit 1; }

    #clean log and jpg files
    cleanFile "${dl_logfile/.log/*.log}" "$dl_localmountpath/log"
    cleanFile "*.jpg" "$dl_localmountpath/log"

    #create lock file for control file, and this is the common flag file for python 
    echo "lock" > $dl_localmountpath'/logo_dl_learning/'$dl_controlfile'.lock'

    #get mods.log file full path and name
    dl_testlogfile=$(find -type f -name "mods.log")
    if [ -z $dl_testlogfile ]; then
        dl_testlogfile=$(find -type f -name "mods" | sort | head -n1)'.log'
    fi

    clear
    echo -e "\nRunning LED test for $dl_ledstatus status ..." | createLog $dl_testlogfile
    rm -f $dl_controlfile

    #make sure the test status is STOP
    echo -e "\nMake sure that the Python script is running well in the Windows system.\n"
    while true; do
        cp $dl_localmountpath'/logo_dl_learning/'$dl_controlfile .
        if [ "$(grep "TestStatus=" $dl_controlfile | cut -f2 -d'=' | tr -d "\r")" == "STOP" ]; then
            sed -i "/^LEDStatus=/s/=.*/=${dl_ledstatus}/" $dl_controlfile
            sed -i "/^TestChannel=/s/=.*/=${dl_testchannel}/" $dl_controlfile
            sed -i "/^TestStatus=/s/=.*/=RUN/" $dl_controlfile
            sync; sleep 1
            break
        fi
        sleep 2
    done

    #update the control file in Windows system
    cp $dl_controlfile $dl_localmountpath'/logo_dl_learning/'$dl_controlfile
    sync; sleep 1
    dl_start_time="$(date +%s)"

    #default test time is 8s for the operation of the python script
    rm -f $dl_localmountpath'/logo_dl_learning/'$dl_controlfile'.lock'
    sleep 8

    #check test result
    while true; do
        dl_running_time=$(expr $(date +%s) - $dl_start_time)
        if [ $dl_running_time -gt $dl_timeout ]; then
            cleanFile "dl_lock" "$dl_localmountpath"
            echo -e "\nError Code = 000000997001 (Timeout for DL LED test)\n" | createLog $dl_testlogfile
            displayFail | createLog $dl_testlogfile
            exit 1
        fi

        #get the log file name
        dl_logfile="$(find $dl_localmountpath/log -type f -name "LEDTest*.log" | sort | tail -n1)"
        dl_logfile=${dl_logfile/#*\//}
        
        if [[ $dl_logfile && "$(grep "TestStatus=" $dl_localmountpath'/logo_dl_learning/'$dl_controlfile | cut -f2 -d'=' | tr -d "\r")" == "STOP" ]]; then
            #save log and jpg
            echo -e "\n" >> $dl_testlogfile
            cat $dl_localmountpath/log/$dl_logfile >> $dl_testlogfile
            echo -e "\nThe raw LED pictures:" >> $dl_testlogfile
            find $dl_localmountpath/log/ -type f -name "*.jpg" -exec basename {} \; >> $dl_testlogfile
            cp $dl_localmountpath/log/*.jpg ${dl_testlogfile/%mods.log/}

            if [ $(grep "fail" $dl_localmountpath/log/$dl_logfile -c) -gt 0 ]; then
                cleanFile "dl_lock" "$dl_localmountpath"
                echo -e "\nError Code = 000000997002 (Failure was found for DL LED default ON status test)\n" | createLog $dl_testlogfile
                displayFail | createLog $dl_testlogfile
                exit 1
            fi

            if [ $(grep "pass" $dl_localmountpath/log/$dl_logfile -c) -eq 2 ]; then
                echo -e "\nPASS for the LED ON status by default!\n" | createLog $dl_testlogfile
                break
            fi
        fi
        sleep 2
    done

    #get the amount of the led command line
    dl_subcmdline_count="$(echo "$dl_cmdline" | grep \; -o | grep \; -c)"

    #run all mods command line to set LED status
    for((i=0;i<=$dl_subcmdline_count;i++)); do
        j=$(expr $i + 1)
        dl_subcmdline="$(echo $dl_cmdline | cut -f$j -d';')"

        #get LED status from the command line
        if [ $(echo $dl_subcmdline | grep "\-status 0 ||"  -c) -eq 1 ]; then
            dl_ledstatus=OFF
        elif [ $(echo $dl_subcmdline | grep "\-status [1-9]" -c) -eq 1 ]; then
            dl_ledstatus=ON
        else
            cleanFile "dl_lock" "$dl_localmountpath"
            echo -e "\nWrong argument for LED status in the mods command line!\n"
            exit 1
        fi

        #run mods to set LED status
        runItemTest "LED test for $dl_ledstatus status" "$dl_subcmdline"

        #clean log and jpg files
        cleanFile "$dl_logfile" "$dl_localmountpath/log"
        cleanFile "*.jpg" "$dl_localmountpath/log"

        #create lock file for control file
        echo "lock" > $dl_localmountpath'/logo_dl_learning/'$dl_controlfile'.lock'

        clear
        echo -e "\nRunning LED test for $dl_ledstatus status ..." | createLog $dl_testlogfile
        rm -f $dl_controlfile

        #make sure the test status is STOP
        echo -e "\nMake sure that the Python script is running well in the Windows system.\n"
        while true; do
            cp $dl_localmountpath'/logo_dl_learning/'$dl_controlfile .
            if [ "$(grep "TestStatus=" $dl_controlfile | cut -f2 -d'=' | tr -d "\r")" == "STOP" ]; then
                sed -i "/^LEDStatus=/s/=.*/=${dl_ledstatus}/" $dl_controlfile
                sed -i "/^TestStatus=/s/=.*/=RUN/" $dl_controlfile
                sync; sleep 1
                break
            fi
            sleep 2
        done

        #update the control file in Windows system
        cp $dl_controlfile $dl_localmountpath'/logo_dl_learning/'$dl_controlfile
        sync; sleep 1
        dl_start_time="$(date +%s)"

        #default test time is 8s for the operation of the python script
        rm -f $dl_localmountpath'/logo_dl_learning/'$dl_controlfile'.lock'
        sleep 8
    
        #check test result
        while true; do
            dl_running_time=$(expr $(date +%s) - $dl_start_time)
            if [ $dl_running_time -gt $dl_timeout ]; then
                cleanFile "dl_lock" "$dl_localmountpath"
                echo -e "\nError Code = 000000997001 (Timeout for DL LED test)\n" | createLog $dl_testlogfile
                displayFail | createLog $dl_testlogfile
                exit 1
            fi

            dl_logfile="$(find $dl_localmountpath/log -type f -name "LEDTest*.log" | sort | tail -n1)"
            dl_logfile=${dl_logfile/#*\//}
            
            if [[ $dl_logfile && "$(grep "TestStatus=" $dl_localmountpath'/logo_dl_learning/'$dl_controlfile | cut -f2 -d'=' | tr -d "\r")" == "STOP" ]]; then
                echo -e "\n" >> $dl_testlogfile
                cat $dl_localmountpath/log/$dl_logfile >> $dl_testlogfile
                echo -e "\nThe raw LED pictures:" >> $dl_testlogfile
                find $dl_localmountpath/log/ -type f -name "*.jpg" -exec basename {} \; >> $dl_testlogfile
                cp $dl_localmountpath/log/*.jpg ${dl_testlogfile/%mods.log/}

                if [ $(grep "fail" $dl_localmountpath/log/$dl_logfile -c) -gt 0 ]; then
                    cleanFile "dl_lock" "$dl_localmountpath"
                    echo -e "\nError Code = 000000997003 (Failure was found for DL LED ${dl_ledstatus} status test)\n" | createLog $dl_testlogfile
                    displayFail | createLog $dl_testlogfile
                    exit 1
                fi
    
                if [ $(grep "pass" $dl_localmountpath/log/$dl_logfile -c) -eq 2 ]; then
                    echo -e "\nPASS for the LED ${dl_ledstatus} status!\n" | createLog $dl_testlogfile
                    [ $i -eq $dl_subcmdline_count ] && { echo -e "\nError Code = 000000000000 (ok), the DL LED test passed!\n" | createLog $dl_testlogfile; cleanFile "dl_lock" "$dl_localmountpath"; displayPass | createLog $dl_testlogfile; }
                    break
                fi
            fi
            sleep 2
        done
    done
}


#check P/N, marketing name
function chkProject() {
    local rc=0
    local inforom_flag=0
    local checkpnlog=$1
    local checkpn=$2
    local nvflashpn
    local iromflashpn
    local dutcount
    local dutindex
    local nvflashtool
    local iromflashtool
    local checkpnstarttime
    local checkpnendtime
    local sign_on_pn
    local project_pn
    local device_name
    local marketing_name
    local inforom_pn
    local flashtool=0

    #check argument and to upper case
    if [ -n "$checkpn" ]; then
        [[ (-n `echo $checkpn | grep "^[0-9]"` || -z `echo $checkpn | grep -i "sku"`) ]] && { echo -e "\nWrong argument!\n"; exit 1; }
        
        echo -en "\nDesired P/N : $checkpn"
        #to upper case, and update the sku format
        checkpn="${checkpn^^}"
        [[ (`echo $checkpn | awk -F "SKU" '{print $2}' | wc -L` -gt 4 || -z `echo $checkpn | awk -F "SKU" '{print $2}' | grep "^[0-9]$\|^[0-9]\{2\}$\|^[0-9]\{3\}$\|^[0-9]\{4\}$"`) ]] && { echo -e "\nWrong SKU argument!\n"; exit 1; }
        while [ `echo $checkpn | awk -F "SKU" '{print $2}' | wc -L` -lt 4 ]; do
            checkpn="${checkpn/SKU/SKU0}"
            [[ `echo $checkpn | awk -F "SKU" '{print $2}' | wc -L` -eq 4 ]] && break
        done
        
    fi

    #time stamp
    checkpnstarttime=`date +%s`
    echo -n "Checking start: " > $checkpnlog
    date +"%F %T" -d @${checkpnstarttime} >>$checkpnlog

    #check tool
    if [ -f "nvflash_mfg" ]; then
        nvflashtool="nvflash_mfg"
        flashtool=1
    else
        if [ -f "nvflash" ];then
            nvflashtool="nvflash"
        elif [ -f "nvflash_eng" ];then
            nvflashtool="nvflash_eng"
        else
            echo -e "\nNo nvflash or nvflash_mfg or nvflash_eng tool in the path!\n" | tee -a $checkpnlog
            exit 1
        fi
    
        if [ -f "iromflsh_ext" ];then
            iromflashtool="iromflsh_ext"
        elif [ -f "iromflsh_eng" ];then
            iromflashtool="iromflsh_eng"
        else
            echo -e "\nNo iromflsh_ext or iromflsh_eng tool in the path!\n" | tee -a $checkpnlog
            exit 1
        fi
    fi
    #dut index
    dutcount=`lspci | grep -i "nvidia" | grep -i "audio" -v -c`
    if [ $dutcount -gt 1 ]; then
        echo
        eval "./$nvflashtool -a" | tee -a $checkpnlog
        echo -en "\nPlease input the DUT index number: "
        read -n1 dutindex
        if [ -z "$(echo ${dutindex} | grep "^[0-9]$")" ]; then
            echo -e "\n\nWrong input of the index number which should be one digit!"
        fi

        while [ -z "$(echo ${dutindex} | grep "^[0-9]$")" ]; do
            echo -en "\nPlease input the DUT index number again: "
            read -n1 dutindex
        done
        echo
    else
        dutindex=0
    fi
    
    #read vbios
    eval "./$nvflashtool -v -i ${dutindex} >> $checkpnlog 2>&1" || { echo -e "\nError when running ${nvflashtool}!" | tee -a $checkpnlog; exit 1; }
    
    #read inforom
    if [ $flashtool -eq 1 ]; then
        eval "./$nvflashtool --rdobd -i ${dutindex} >> $checkpnlog 2>&1" || { echo -e "\nError when running ${nvflashtool}!" | tee -a $checkpnlog; exit 1; }
    else
        eval "./$iromflashtool -o -i ${dutindex} >> $checkpnlog 2>&1" || { echo -e "\nError when running ${iromflashtool}!" | tee -a $checkpnlog; exit 1; }
    fi

    [[ -n "$checkpn" ]] && echo -e "\n[INPUT]\nDesired P/N\t\t\t:\t$checkpn" | tee -a $checkpnlog

    #parse nvflash result
    #check Project and Sign-On Message w/ nvflash
    [[ -z `grep -i "Sign-On Message" $checkpnlog` ]] && { echo -e "\nError when parsing the Sign-On Message!" | tee -a $checkpnlog; exit 1; }
    [[ -z `grep "Project" $checkpnlog` ]] && { echo -e "\nError when parsing the Project!" | tee -a $checkpnlog; exit 1; }
    [[ -z `grep "Device Name(s)" $checkpnlog` ]] && { echo -e "\nError when parsing the Device Name(s)!" | tee -a $checkpnlog; exit 1; }
    
    sign_on_pn=`grep -i "Sign-On Message" $checkpnlog | awk -F ": " '{print $2}'`
    echo -en "\n[VBIOS SETTING]" | tee -a $checkpnlog 
    echo -en "\nVBIOS Sign-On Message\t\t:\t$sign_on_pn" | tee -a $checkpnlog
    sign_on_pn=`echo $sign_on_pn | awk -F " " '{print $2$3$4}'`
    sign_on_pn="${sign_on_pn^^}"

    while [ `echo $sign_on_pn | awk -F "SKU" '{print $2}' | wc -L` -lt 4 ]; do
            sign_on_pn="${sign_on_pn/SKU/SKU0}"
            [[ `echo $sign_on_pn | awk -F "SKU" '{print $2}' | wc -L` -eq 4 ]] && break
    done

    project_pn=`grep "Project" $checkpnlog | awk -F ": " '{print $2}'`
    echo -en "\nVBIOS Project\t\t\t:\t$project_pn" | tee -a $checkpnlog

    #change format
    project_pn="${project_pn/-/SKU}"
    project_pn="${project_pn^^}"

    if [ `echo $sign_on_pn | wc -L` -gt `echo $project_pn | wc -L` ]; then
        project_pn=${sign_on_pn:0:$(expr `echo $sign_on_pn | wc -L` - `echo $project_pn | wc -L`)}$project_pn        
    fi

    device_name=`grep "Device Name(s)" $checkpnlog | awk -F ": " '{print $2}'`
    echo -en "\nVBIOS Device Name(s)\t\t:\t$device_name" | tee -a $checkpnlog
    device_name="${device_name^^}"

    #parse iromflash result
    if [ -n "$(grep "InfoROM image is not present" $checkpnlog)" ]; then
        echo -e "\n\nThe DUT InfoRom image is not present!" | tee -a $checkpnlog
    else
        inforom_flag=1
        echo -en "\n\n[InfoROM SETTING]" | tee -a $checkpnlog 
        #parse p/n
        inforom_pn=`grep "Board699PartNumber:" $checkpnlog | awk -F ": " '{print $2}'`
        echo -en "\nInfoROM Board699PartNumber\t:\t${inforom_pn}" | tee -a $checkpnlog
        inforom_pn="${inforom_pn^^}"
        #change format
        if [ `echo $inforom_pn | wc -L` -eq 18 ]; then
            inforom_pn=`echo $inforom_pn | awk -F "-" '{print $2"SKU"$3}'`
            inforom_pn="${inforom_pn:1}"
            if [ `echo $sign_on_pn | wc -L` -gt `echo $inforom_pn | wc -L` ]; then
                inforom_pn=${sign_on_pn:0:$(expr `echo $sign_on_pn | wc -L` - `echo $inforom_pn | wc -L`)}$inforom_pn        
            fi
        fi

        #parse marketing name
        marketing_name=`grep "MarketingName:" $checkpnlog | awk -F ": " '{print $2}'`
        echo -e "\nInfoROM MarketingName\t\t:\t$marketing_name" | tee -a $checkpnlog
        marketing_name="${marketing_name^^}"
    fi

    #check vbios p/n
    if [ -n "$checkpn" ]; then
        [[ "$checkpn" != "$sign_on_pn" ]] && { echo -en "\nMismatch between the input and VBIOS Sign-On Message!" | tee -a $checkpnlog; rc=1; }
        [[ "$sign_on_pn" != "$project_pn" ]] && { echo -en "\nMismatch between the VBIOS Sign-On Message and VBIOS Project!" | tee -a $checkpnlog; rc=1; }
    else
        [[ "$sign_on_pn" != "$project_pn" ]] && { echo -en "\nMismatch between the VBIOS Sign-On Message and VBIOS Project!" | tee -a $checkpnlog; rc=1; }
    fi
    #inforom check
    if [ $inforom_flag -eq 1 ]; then 
        [[ "$sign_on_pn" != "$inforom_pn" ]] && { echo -en "\nMismatch between the VBIOS Sign-On Message and InfoROM Board699PartNumber!" | tee -a $checkpnlog; rc=1; }
        [[ "$device_name" != "$marketing_name" ]] && { echo -en "\nMismatch between the VBIOS Device Name and InfoROM Marketing Name!" | tee -a $checkpnlog; rc=1; }
    fi

    #for reno
    [[ $rc -eq 1 ]] && echo -e "\n\nError Code = 999 (Mismatch)" >> $checkpnlog || echo -e "\n\nError Code = 000000000000 (ok)" >> $checkpnlog

    echo | tee -a $checkpnlog 
    [[ $rc -eq 1 ]] && displayFail | tee -a $checkpnlog || displayPass | tee -a $checkpnlog

    checkpnendtime=`date +%s`
    
    echo -e "Totle time: $(($checkpnendtime-$checkpnstarttime))s" >> $checkpnlog
    #for reno
    echo -e "MODS end : $(date +"%F %T" -d @${checkpnendtime}) [$(($checkpnendtime-$checkpnstarttime)).000 seconds ]" >> $checkpnlog

    #end
    echo -en "\nChecking end: $(date +"%F %T" -d @${checkpnendtime})\n" >> $checkpnlog
}
###############################################################################
#main

#CTRL-C override for killing background processes
trap terminate_all SIGHUP SIGINT SIGTERM
set -o pipefail

disablePowerSave

#parse argument
auto_run=0
save_test_time=0
no_sn=0
no_did=0
check_led=0
deep_learning=0
run_on_error=0

for i in $@; do
    if [ "$i" == "-v" ] || [ "$i" == "--version" ]; then
        printRevision
        exit 0
    fi
done

for i in $@; do
    if [ "$i" == "-h" ] || [ "$i" == "--help" ]; then
        printUsage
        exit 0
    fi
done

runningmode=$1
testoption=$2

[[ ("$runningmode" != "-i" && "$runningmode" != "--item" && "$runningmode" != "-s" && "$runningmode" != "--station" && "$runningmode" != "-c" && "$runningmode" != "--check")  ]] &&  { echo -e "Wrong test mode! Test mode must be -i or -s!\n"; printUsage; exit 1; }

for i in $@; do
    [[ "$i" == "-a" || "$i" == "--auto" ]] && auto_run=1
    [[ "$i" == "-t" || "$i" == "--time" ]] && save_test_time=1
    [[ "$i" == "-no_sn" || "$i" == "-skip_sn_check" ]] && no_sn=1
    [[ "$i" == "-no_did" || "$i" == "-skip_did_check" ]] && no_did=1
    [[ "$i" == "-check_led" ]] && check_led=1
    [[ "$i" == "-dl" ]] && deep_learning=1
    [[ "$i" == "-run_on_error" ]] && run_on_error=1
done

#disable wrong argument
[[ $check_led -eq 1 && $deep_learning -eq 1 ]] && check_led=0

#record start time
[[ $save_test_time -eq 1 ]] && time_start=`date +%s`

#for item test mode
if [ "$runningmode" == "-i" ] || [ "$runningmode" == "--item" ]; then
    #check file
    configfile="test1.cfg"
    checkFileExist $configfile
    changeFileToUnixFormat $configfile
    checkBadPattern $configfile

    #variable
    BARCODE=()
    suffix_option="_cmd_line="
    
    #check test item argument
    [[ -z "$(grep $testoption$suffix_option $configfile)" && $testoption != "chkled" ]] && echo -e "Wrong test item argument!\n" &&  printUsage && exit 1

    #make sure the test item option is unique
    [ `grep "^$testoption$suffix_option" $configfile -c` -gt 1 ] && { echo -e "Test item argument is not unique in $configfile!\n"; grep "^$testoption$suffix_option" $configfile -n; exit 1; }
    
    #clean log/jso/mle files
    [[ $save_test_time -eq 1 ]] && { cleanFile "mods.log" "."; cleanFile "mods*.jso" "."; cleanFile "mods*.mle" "."; cleanFile "${testoption}.log"; cleanFile "${testoption}.jso"; cleanFile "${testoption}.mle"; cleanFile "*result.log"; cleanFile "group.log"; } || { cleanFile "*.log" "."; cleanFile "*.jso" "."; cleanFile "*.mle" "."; }

    #handle test item argument
    if [[ $testoption = "hdmi" || "$(echo $testoption | grep "^hdmi[0-9a-zA-Z]$")" ]] && [ `grep "$testoption$suffix_option" $configfile -c` -gt 1 ]; then
        hdmi_item_amount=`grep "$testoption$suffix_option" $configfile -c`  
        for ((i=1; i<=${hdmi_item_amount}; i++)); do
            item_test_cmd_line=`grep $testoption$suffix_option $configfile | sed -n ${i}p | awk -F "$suffix_option" '{printf $2}'`
            hdmi_testoption=`grep $testoption$suffix_option $configfile | sed -n ${i}p | awk -F "$suffix_option" '{printf $1}'`
            if [ $auto_run -eq 1 ]; then
                hdmi_prefix_option="_prefix_cmd_line="
                if [ -n "$(grep $hdmi_testoption$hdmi_prefix_option $configfile)" ];then
                    hdmi_test_prefix_cmd_line=`grep $hdmi_testoption$hdmi_prefix_option $configfile | awk -F "$hdmi_prefix_option" '{printf $2}'`
                    item_test_cmd_line=$hdmi_test_prefix_cmd_line';'$item_test_cmd_line           
                fi
                hdmi_suffix_option="_suffix_cmd_line="
                if [ -n "$(grep $hdmi_testoption$hdmi_suffix_option $configfile)" ];then
                    hdmi_test_suffix_cmd_line=`grep $hdmi_testoption$hdmi_suffix_option $configfile | awk -F "$hdmi_suffix_option" '{printf $2}'`
                    item_test_cmd_line=$item_test_cmd_line';'$hdmi_test_suffix_cmd_line  
                fi
            else
                echo -e "\nNOTE:"
                echo -e "Shift the HDMI monitor display by remote controller to the proper HDMI input!\n"
            fi
            #run test
            runItemTest "$hdmi_testoption" "$item_test_cmd_line"
        done
    elif [[ ${testoption,,} = "act" || ${testoption,,} = "acoustic" ]] && [[ auto_run -eq 1 ]]; then
        item_test_cmd_line=`grep $testoption$suffix_option $configfile  | awk -F "=" '{printf $2}'`

        ACTOPTION=('WindowSharePath' 'User' 'Password' 'ActControlFile' 'ActLogFile' 'TestChannel' 'LocalMountPath')
        #check auto act options 
        for i in ${!ACTOPTION[@]}; do
            [ `grep -i "^${ACTOPTION[i]}=" $configfile -o | grep -i "^${ACTOPTION[i]}=" -c` -gt 1 ]  && echo -e "Wrong ${ACTOPTION[i]} setting for auto acoustic test in $configfile!\n" && exit 1
            [ `grep -i "^${ACTOPTION[i]}=" $configfile -o | grep -i "^${ACTOPTION[i]}=" -c` -ne 1 ]  && echo -e "Can't find ${ACTOPTION[i]} setting for auto acoustic test in $configfile!\n" && exit 1
        done

        #parse auto act options
        windowsharepath=`grep -i "^${ACTOPTION[0]}=" $configfile | cut -f2 -d'='`
        [[ (-z "$windowsharepath" || -z `echo $windowsharepath | grep "^//[1-9]"`) ]] && echo -e "Wrong ${ACTOPTION[0]} setting for auto acoustic test in $configfile!\n" && exit 1
        user=`grep -i "^${ACTOPTION[1]}=" $configfile | cut -f2 -d'='`
        [ -z "$user" ] && echo -e "Wrong ${ACTOPTION[1]} setting for auto acoustic test in $configfile!\n" && exit 1
        password=`grep -i "^${ACTOPTION[2]}=" $configfile | cut -f2 -d'='`
        [ -z "$password" ] && echo -e "Wrong ${ACTOPTION[2]} setting for auto acoustic test in $configfile!\n" && exit 1
        actcontrolfile=`grep -i "^${ACTOPTION[3]}=" $configfile | cut -f2 -d'='`
        [ -z "$actcontrolfile" ] && echo -e "Wrong ${ACTOPTION[3]} setting for auto acoustic test in $configfile!\n" && exit 1
        actlogfile=`grep -i "^${ACTOPTION[4]}=" $configfile | cut -f2 -d'=' `
        [ -z "$actlogfile" ] && echo -e "Wrong ${ACTOPTION[4]} setting for auto acoustic test in $configfile!\n" && exit 1
        testchannel=`grep -i "^${ACTOPTION[5]}=" $configfile | cut -f2 -d'='`
        [ -z "$testchannel" ] && echo -e "Wrong ${ACTOPTION[5]} setting for auto acoustic test in $configfile!\n" && exit 1
        localmountpath=`grep -i "^${ACTOPTION[6]}=" $configfile | cut -f2 -d'='`
        [ -z "$localmountpath" ] && echo -e "Wrong ${ACTOPTION[6]} setting for auto acoustic test in $configfile!\n" && exit 1

        #mount windows share
        if [ -z "$(mount | grep "$windowsharepath")" ]; then
            mkdir -p $localmountpath
            mount -t cifs -o user=$user,password=$password $windowsharepath $localmountpath || exit $?
            [ -z "$(mount | grep "$windowsharepath")" ] && echo -e "Can't mount $windowsharepath\n" && exit 1
        fi

        #check device is busy or not
        checkLockFile "lock" "$localmountpath"

        #check $actControlFile
        [ ! -f $localmountpath'/'$actcontrolfile ] && echo -e "Can't find $actcontrolfile in $windowsharepath!\n" && cleanFile "lock" "$localmountpath" && exit 1
        #sed -i 's/\r//g' $actcontrolfile

        #set the teststatus to STOP and remove log in windows
        [ `grep "^TestStatus=" $localmountpath'/'$actcontrolfile -o | grep "^TestStatus=" -c` -ne 1 ] && echo -e "$actcontrolfile is corrupted, \"TestStatus\" setting is wrong!\n" && cleanFile "lock" "$localmountpath" && exit 1
        cleanFile "$actlogfile" "$localmountpath"
        
        if [ `grep "TestStatus=" $localmountpath'/'$actcontrolfile | cut -f2 -d'=' | tr -d "\r"` = "RUN" ]; then
            sed -i "/^TestStatus=/s/=.*/=STOP/" $localmountpath'/'$actcontrolfile
            sleep 1
            cleanFile "$actLogFile" "$localmountpath"
        fi

        #set the teststatus to RUN
        sed -i "/^TestStatus=/s/=.*/=RUN/" $localmountpath/$actcontrolfile
        sync
        sync
        sync

        #run test
        runItemTest "$testoption" "$item_test_cmd_line"
        clear

        #set the teststatus to STOP
        sed -i "/^TestStatus=/s/=.*/=STOP/" $localmountpath'/'$actcontrolfile
        
        #check mods.log
        testlogfile=`find -type f -name "mods.log"`
        testlogfile=${testlogfile//.\//}
        [ -z $testlogfile ] && cleanFile "lock" "$localmountpath" && { echo -e "\nCan't find mods.log!\n" | createLog $testlogfile; } && { displayFail | createLog $testlogfile; } && exit 1
        
        #below 6 lines are very important, please REVISE it very carefully
        sleep 1.2
        [ -z  `ls $localmountpath | grep "^$actlogfile$"` ] && sleep 1
        if [ -z `ls $localmountpath | grep "^$actlogfile$"` ]; then
            sleep 2
            [ ! -f $localmountpath'/'$actlogfile ] && cleanFile "lock" "$localmountpath" && { echo -e "\nCan't find the $localmountpath/$actlogfile!\n" | createLog $testlogfile; } && { displayFail | createLog $testlogfile; } && exit 1
        fi

        #check pass/fail
        echo -e "\n" | createLog $testlogfile
        testthreshold=`grep "PassFailThreshold" $localmountpath'/'$actcontrolfile | awk -F "=" '{print $2}'`
        testfreq=`grep "${testchannel}TestFrequency" $localmountpath'/'$actlogfile | awk -F "=" '{print $2}'`
        testamp=`grep "${testchannel}TestAmplitude" $localmountpath'/'$actlogfile | awk -F "=" '{print $2}'`

        retrytimes=0
        while true; do
            [[ -n $testfreq && -n $testamp ]] && break
        
            if [ $retrytimes -eq 3 ]; then
                cleanFile "lock" "$localmountpath"
                echo -e "\nFailed to parse the ${testchannel}TestFrequency or ${testchannel}TestAmplitude for $retrytimes times." | createLog $testlogfile
                echo -e "Please check the test station setting or retest the DUT.\n" | createLog $testlogfile
                cat $localmountpath'/'$actlogfile >> $testlogfile
                displayFail | createLog $testlogfile
                exit 1
            fi
        
            ((retrytimes++))
            echo -e "${testchannel}TestFrequency or ${testchannel}TestAmplitude can't be parsed properly!" | createLog $testlogfile
            echo -e "Try to parse the ${testchannel}TestFrequency and ${testchannel}TestAmplitude value again for times $retrytimes...\n" | createLog $testlogfile
            #set the teststatus to STOP
            sed -i "/^TestStatus=/s/=.*/=STOP/" $localmountpath'/'$actcontrolfile
            sleep $retrytimes
            testfreq=`grep "${testchannel}TestFrequency" $localmountpath'/'$actlogfile | awk -F "=" '{print $2}'`
            testamp=`grep "${testchannel}TestAmplitude" $localmountpath'/'$actlogfile | awk -F "=" '{print $2}'`
        done

        #get test result
        testresult=$(echo $testamp $testthreshold | awk '{if ($1>$2) print "FAIL";else print "PASS"}')
        
        echo "${testchannel}TestResult=$testresult" | createLog $testlogfile
        echo "${testchannel}PassFailThreshold=$testthreshold" | createLog $testlogfile
        echo "${testchannel}TestFrequency=$testfreq" | createLog $testlogfile
        echo "${testchannel}TestAmplitude=$testamp" | createLog $testlogfile

        if [ "$testresult" = "FAIL" ]; then
            cleanFile "lock" "$localmountpath"
            echo -e "\nError Code = 000000999001 (the auto acoustic test failed)\n" | createLog $testlogfile
            displayFail | createLog $testlogfile
            exit 1
        elif [ "$testresult" = "PASS" ]; then
            cleanFile "lock" "$localmountpath"
            echo -e "\nError Code = 000000000000 (ok), the auto acoustic test passed!\n" | createLog $testlogfile
            displayPass | createLog $testlogfile
        else
            cleanFile "lock" "$localmountpath"
            echo -e "\nCan't parse proper ${testchannel}TestResult, please check $localmountpath/$actlogfile!\n" | createLog $testlogfile
            displayFail | createLog $testlogfile
            exit 1
        fi

        #check if testing led
        [[ $check_led -eq 1 ]] && { echo -e "\nRunning chkled ..."; chkled "$configfile"; }

        #check if testing DL LED
        [[ $deep_learning -eq 1 ]] && { echo -e "\nRunning DL LED test ..."; chkled_dl "$configfile"; }

    #for check led
    elif [[ ${testoption,,} == "chkled" || ${testoption,,} == "checkled" || ${testoption,,} == "-check_led" ]]; then
        [[ $auto_run -eq 0 ]] && headMsg $testoption || echo -e "\nRunning $testoption ..."
        chkled "$configfile"

    #for DL LED testing
    elif [ ${testoption,,} == "dl" ]; then
        [[ $auto_run -eq 0 ]] && headMsg $testoption || echo -e "\nRunning $testoption ..."
        chkled_dl "$configfile"

    #for regular item test
    else
        item_test_cmd_line=`grep "^$testoption$suffix_option" $configfile  | awk -F "=" '{printf $2}'`
        runItemTest "$testoption" "$item_test_cmd_line"

        #check if testing led
        [[ $check_led -eq 1 ]] && { [[ $auto_run -eq 0 ]] && headMsg "chkled"; echo -e "\nRunning chkled ..."; chkled "$configfile"; }

        #check if testing DL LED
        [[ $deep_learning -eq 1 ]]&& { [[ $auto_run -eq 0 ]] && headMsg "DL LED test"; echo -e "\nRunning DL LED test ..."; chkled_dl "$configfile"; }
    fi
    
    #save log/jso/mle file
    testlogfile=`find -type f -name "mods.log"`
    [[ -n $testlogfile && ! -f ${testlogfile//.\/*\//} ]] && cp ${testlogfile//.\//} .

    #add > /dev/null 2>&1 to ignore the duplicated file in the diag path
    [[ -n $testlogfile && $save_test_time -eq 1 ]] && cp ${testlogfile//.\//} $testoption.log > /dev/null 2>&1

    testjsofile=`find -type f -name "mods.jso"`
    [[ -n $testjsofile && ! -f ${testjsofile//.\/*\//}  ]] && cp ${testjsofile//.\//} .
    [[ -n $testjsofile && $save_test_time -eq 1 ]] && cp ${testjsofile//.\//} $testoption.jso > /dev/null 2>&1

    testmlefile=`find -type f -name "mods.mle"`
    [[ -n $testmlefile && ! -f ${testmlefile//.\/*\//}  ]] && cp ${testmlefile//.\//} .
    [[ -n $testmlefile && $save_test_time -eq 1 ]] && cp ${testmlefile//.\//} $testoption.mle > /dev/null 2>&1


#for station mode
elif [ "$runningmode" == "-s" ] || [ "$runningmode" == "--station" ]; then
    #check file
    configfile="test1.cfg"
    checkFileExist $configfile
    changeFileToUnixFormat $configfile
    checkConfig $configfile $testoption
    checkBadPattern $configfile
    
    #define array
    PIDLIST=()
    NAMELIST=()
    STATUSLIST=()
    
    # Time in seconds between launching the concurrent tests
    # This delay reduces the resource contention between the instances of mods
    PAUSE_SEC=4
    
    TESTITEM=()
    TESTMODE=()
    TESTTIME=()
    TESTTIMEOUT=()
    TESTCMD=()
    GPULIST=()
    SNLIST=()
    ERRORCODE=()
    
    #for display interface usage
    TESTSTATION=()
    TESTSTATION[0]=$testoption
    
    RUNNINGITEM=()
    RUNNINGTIME=()
    RUNNINGTIMEOUT=()
    RUNNINGSTARTTIME=()
    RUNNINGPERCENTAGE=()
    
    SCRIPTPATH=()
    SCRIPTPATH[0]=`pwd`
    
    OVERALLTIME=()
    OVERALLTIME[0]=0

    ALLFAIL=()
    ALLFAIL[0]=0

    #flag for finished
    ALLFINISHED=()
    ALLFINISHED[0]=0

    #parse gpu list
    parseGPUList $configfile $testoption

    #clean log/jso files
    if [ $save_test_time -eq 1 ]; then
        for i in ${!GPULIST[@]}; do
            cleanFile "$i.log" "."
            cleanFile "$i.jso" "."
            cleanFile "$i.mle" "."
        done

        cleanFile "mods.log" "."
        cleanFile "mods*.jso" "."
        cleanFile "mods*.mle" "."
        cleanFile "result.log" "."
        cleanFile "${testoption}*.log"
        cleanFile "${testoption}*.jso"
        cleanFile "${testoption}*.mle"
    else
        cleanFile "*.log" "."
        cleanFile "*.jso" "."
        cleanFile "*.mle" "."
    fi

    #parse config file
    modsprefix="-l ../\${i}.log -a"
    modssuffix=" -json_append ../\${i}.jso > /dev/null || exit \$?"
    flashsuffix="-B \$gpu -L ../\${i}.log --append > /dev/null 2>&1"
    commonmodeprefix="-l ../common.log"
    commonmodesuffix=" -json_append ../common.jso > /dev/null || exit \$?"
    modsdevice="-only_pci_dev \$gpu"
    
    i=0
    while read -r line; do
        [ -z "$(echo $line)" ] || [ -n "$(echo $line | grep '^#')" ] && continue
        if [ -n "$(echo $line | grep "^\"$testoption\"")" ]; then
            TESTITEM[$i]="$(echo $line | cut -f4 -d'"')"
            TESTMODE[$i]=`echo $line | cut -f6 -d'"'`
            TESTTIME[$i]=`echo $line | cut -f8 -d'"'`
            TESTTIMEOUT[$i]=`echo $line | cut -f10 -d'"'`
            TESTCMD[$i]=`echo $line | cut -f12 -d'"'`

            #remove leading and tailing whitespaces
            TESTCMD[$i]=`echo ${TESTCMD[$i]}`
            #remove tailing >, /dev/null, ||, exit $?
            TESTCMD[$i]=${TESTCMD[$i]/%exit \$?/};TESTCMD[$i]=`echo ${TESTCMD[$i]}`
            TESTCMD[$i]=${TESTCMD[$i]/%||/};TESTCMD[$i]=`echo ${TESTCMD[$i]}`
            TESTCMD[$i]=${TESTCMD[$i]/%\/dev\/null/};TESTCMD[$i]=`echo ${TESTCMD[$i]}`
            TESTCMD[$i]=${TESTCMD[$i]/%>/};TESTCMD[$i]=`echo ${TESTCMD[$i]}`

            #TBD, for progress usage
            OVERALLTIME[0]=$((${OVERALLTIME[0]}+${TESTTIME[$i]}))

            #change command line for json/log usage
            case ${TESTMODE[$i]} in
                "common")
                    TESTCMD[$i]=${TESTCMD[$i]//.\/mods/.\/mods $commonmodeprefix}
                    TESTCMD[$i]="${TESTCMD[$i]}$commonmodesuffix"
                    ;;
                "sequential" | "parallel" | "switched")
                    TESTCMD[$i]=${TESTCMD[$i]//.\/mods/.\/mods $modsprefix}
                    #for flash command line
                    if [[ -n `echo ${TESTCMD[$i]} | grep "nvflash"` || -n `echo ${TESTCMD[$i]} | grep "iromflsh"` ]]; then
                        TESTCMD[$i]=${TESTCMD[$i]//-B/$flashsuffix}
                    fi
                    #for mods command line
                    echo ${TESTCMD[$i]} | grep -iq "mods"
                    [[ $? -eq 0 ]] && TESTCMD[$i]="${TESTCMD[$i]}$modssuffix"
                    TESTCMD[$i]=${TESTCMD[$i]//-only_pci_dev/$modsdevice}
                    ;;
                *) 
                    echo -e "\nWrong test mode \"${TESTMODE[$i]}\" in $configfile!\n"
                    grep -n "$testmode" $configfile
                    exit 1
                    ;;
            esac
            ((i++))
        fi
    done < $configfile

    # Reload MODS kernel driver in multiple-instance mode
    if [ -z $MULTI_MODS_ENABLED ]; then
        [ $(id -u) -ne 0 ] && echo -e "Script must be run as root! Exiting...\n" && exit 1 || :
        export MULTI_MODS_ENABLED=1
        rmmod mods
        modprobe mods multi_instance=1 || { echo -e "Failed to load MODS driver! Exiting...\n"; exit 1; }
    fi
    
    # Init Lists
    reset_lists
    
    #run test items
    for ((i=0;i<${#TESTITEM[@]};i++)); do

        [[ ("${TESTMODE[$i]}" == "common") ]] && runTest "${TESTMODE[$i]}" "${TESTCMD[$i]}"
        
        for ((j=0;j<${#GPULIST[@]};j++)); do
            [[ (${STATUSLIST[j]} != "PENDING" && $run_on_error -ne 1) ]] && continue
            if [ "${TESTMODE[$i]}" == "switched" ]; then
                if [ -n "$(echo "${TESTCMD[$i]}" | grep "\-dev $j")" ]; then
                    TESTCMD[$i]=${TESTCMD[$i]/-dev $j/$modsdevice}
                    runTest "${TESTMODE[$i]}" "${TESTCMD[$i]}" "${GPULIST[j]}" "$j"
                    RUNNINGITEM[j]="${TESTITEM[i]}"
                    RUNNINGTIME[j]="${TESTTIME[$i]}"
                    STATUSLIST[j]="RUNNING"
                    PIDLIST[j]=$!
                    break
                fi
            else
                [[ ("${TESTMODE[$i]}" != "common") ]] && runTest "${TESTMODE[$i]}" "${TESTCMD[$i]}" "${GPULIST[j]}" "$j"
                RUNNINGITEM[j]="${TESTITEM[i]}"
                RUNNINGTIME[j]="${TESTTIME[$i]}"
                STATUSLIST[j]="RUNNING"
                PIDLIST[j]=$!
                [[ ("${TESTMODE[$i]}" == "sequential") ]] && monitor "${TESTTIMEOUT[$i]}" "${TESTTIME[$i]}" "$i"
                [ "${TESTMODE[$i]}" == "parallel" ] && sleep $PAUSE_SEC
            fi
        done
        [ "${TESTMODE[$i]}" != "sequential" ] && monitor "${TESTTIMEOUT[$i]}" "${TESTTIME[$i]}" "$i"
        
        [ "${TESTMODE[$i]}" == "common" ] && handleJsoLog "common"
        #make sure test is not run for common mode
        [ ${ALLFAIL[0]} -eq 1 ] && break        
    done
    
    for i in ${!GPULIST[@]}; do
        if [ ${STATUSLIST[i]} == "PENDING" ]; then
            if [ $run_on_error -eq 1 ]; then
                #if run_on_error is enabled, need to make sure there is no failure in result.log
                if [[ -f result.log && `grep "DUT$i" result.log -c` -gt 0 ]]; then
                    STATUSLIST[i]="FAIL"
                else
                    STATUSLIST[i]="PASS"
                    createOutlineLog "${STATUSLIST[$i]}" "$i"
                fi
            else
                STATUSLIST[i]="PASS"
                createOutlineLog "${STATUSLIST[$i]}" "$i"
            fi
        fi
    done

    ALLFINISHED[0]=1

    clear
    gstatus 
    nlines="`tput lines`"
    tput cup $nlines

    #save log/jso/mle file
    for i in ${!GPULIST[@]}; do
        testlogfile=`find -type f -name "$i.log" | head -n1`
        [[ -n $testlogfile && $save_test_time -eq 1 ]] && cp ${testlogfile//.\//} ${testoption}'-'$i.log

        testjsofile=`find -type f -name "$i.jso" | head -n1`
        [[ -n $testjsofile && $save_test_time -eq 1 ]] && cp ${testjsofile//.\//} ${testoption}'-'$i.jso

        testmlefile=`find -type f -name "$i.mle" | head -n1`
        [[ -n $testmlefile && $save_test_time -eq 1 ]] && cp ${testmlefile//.\//} ${testoption}'-'$i.mle
    done

    testlogfile=`find -type f -name "result.log" | head -n1`
    [[ -n $testlogfile && $save_test_time -eq 1 ]] && cp ${testlogfile//.\//} ${testoption}'-result'.log

#for check mode
elif [ "$runningmode" == "-c" ] || [ "$runningmode" == "--check" ]; then
    #check sign-on, p/n
    chkProject "checkProject.log" "$testoption"

else
    #tbd
    echo
fi

#show/save test time 
[[ $save_test_time -eq 1 ]] && { time_end=`date +%s`; echo "The $testoption test time: `expr $time_end - $time_start` seconds." | tee -a CT.log; }
stty echo 
