/*
 * NVIDIA_COPYRIGHT_BEGIN
 *
 * Copyright 2010-2017 by NVIDIA Corporation.  All rights reserved.  All
 * information contained herein is proprietary and confidential to NVIDIA
 * Corporation.  Any use, reproduction, or disclosure without the written
 * permission of NVIDIA Corporation is prohibited.
 *
 * NVIDIA_COPYRIGHT_END
 */
 
/*
################################################################################################################################
N17x NBMFG Script
 

Rev 01- Initial release

This script has 5 FUNCTIONS:
1. nbmfg: Which uses default Function "userSpec".TEST TIME=12min.This script is intendant for production line testing. 
           For Qualification partners are advised to use mfg.spc file which has more coverage.
2.oqc : Function name "oqaSpec". Test time is around 2 min and intendant for quick PCB testing. 
3.GC6: Function name "gc6_validation". This function is used by NVQUAL. Test time=70Sec
4.Optimus Validation: Function name"optimus_validation".This function is used by NVQUAL.
5.Memory Validation: Function name"mem_validation".This function is used by NVQUAL.
6.Display Validation: Function name"display_validation".This function is used by NVQUAL.

##################################################################################################################################
*/



/*
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    NBMFG SPEC : START
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*/

/*
Sections

1 - Test Conditions:
Where we determine which VF points to run. It includes critical points where
we test intermediate points that are interesting and inflection points that we are interested in.

2 - Test List and Arguments:
Test module definitions and arguments. We can define which VF points to run
on which tests. We can also define test arguments for each VF point.

3 - Execution Script:
Top level execution code. This is where the code is actually read and executed.
It is split into 3 sub sections: inflection points (static), interesting points
(static), and inflection points (jumping)

4 - Function Definitions:
This is where the functions that are used within the execution script are
defined. These should NOT be modified except by the script owner.

-----------------------------------------------------------------------------
*/

g_TestMode = 16;


//***************************************************
// Section 1 - Test Conditions
//***************************************************

//Define Inflection Points for static testing
var g_InflPt =
[
  {PStateNum: 0, LocationStr: "max"},
  {PStateNum: 0, LocationStr: "intersect"},
  {PStateNum: 5, LocationStr: "intersect"},
  {PStateNum: 8, LocationStr: "intersect"}
];

// Parameters for Test 145
var g_Switch_Params =
{
    UseInflectionPts: true,
    UserPStates: [0,5,8],
    PerfSweepTableName: "",
    PerfPointTableName: "",
    PerfJumps: true,
    PerfSweep: false,
    PerfSweepTimeMs: "",
    PerfJumpTimeMs: "",
    PerfPointTimingFP: "[[10, 20000, 20000]]",
    Verbose: false
}

var g_Sweep_Params =
{
    UseInflectionPts: false,
    UserPStates: [0],
    //PerfSpecFile: "mods_stress_test.spe",
    PerfSweepTableName: "",
    PerfPointTableName: "",
    PerfJumps: false,
    PerfSweep: true,
    PerfSweepTimeMs: "",
    PerfJumpTimeMs: "",
    PerfPointTimingFP: "[[10, 20000, 20000]]",
    Verbose: false
}


//************   This function is to isolate N17E-Gx P-state-3 from Quadro non P3  ***************

function updateTestConditionsForN17EGx()
{
    g_InflPt =
    [
        {PStateNum: 0, LocationStr: "max"},
        {PStateNum: 0, LocationStr: "intersect"},
        {PStateNum: 3, LocationStr: "intersect"},
        {PStateNum: 5, LocationStr: "intersect"},
        {PStateNum: 8, LocationStr: "intersect"}
    ];

    // Parameters for Test 145
    g_Switch_Params =
    {
        UseInflectionPts: true,
        UserPStates: [0,3,5,8],
        PerfSweepTableName: "",
        PerfPointTableName: "",
        PerfJumps: true,
        PerfSweep: false,
        PerfSweepTimeMs: "",
        PerfJumpTimeMs: "",
        PerfPointTimingFP: "[[10, 20000, 20000]]",
        Verbose: false
    }

    g_Sweep_Params =
    {
        UseInflectionPts: false,
        UserPStates: [0,3],
        //PerfSpecFile: "mods_stress_test.spe",
        PerfSweepTableName: "",
        PerfPointTableName: "",
        PerfJumps: false,
        PerfSweep: true,
        PerfSweepTimeMs: "",
        PerfJumpTimeMs: "",
        PerfPointTimingFP: "[[10, 20000, 20000]]",
        Verbose: false
    }
}

var g_Sweep_Params_p5 =
{
    UseInflectionPts: false,
    UserPStates: [5],
    //PerfSpecFile: "mods_stress_test.spe",
    PerfSweepTableName: "",
    PerfPointTableName: "",
    PerfJumps: false,
    PerfSweep: true,
    PerfSweepTimeMs: "",
    PerfJumpTimeMs: "",
    PerfPointTimingFP: "[[10, 20000, 20000]]",
    Verbose: false
}

//***************************************************
// Section 2 - Test List and Arguments
//***************************************************

//List of RunOnce-Initial Sanity Tests

var g_InitialTests =
{
   CheckConfig:          {name: "CheckConfig",        number: 1,     pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
   ValidSkuCheck2:       {name: "ValidSkuCheck2",      number: 217,  pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CheckThermalSanity:   {name: "CheckThermalSanity", number: 31,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
 I2CTest:              {name: "I2CTest",            number: 50,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CheckOvertemp:        {name: "CheckOvertemp",      number: 65,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
GpuPllLockTest:       {name: "GpuPllLockTest",   number: 170,     pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                       ,args:   {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
 I2cDcbSanityTest:     {name: "I2cDcbSanityTest",   number: 293,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {UseI2cReads: true}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  //CheckInfoROM:         {name: "CheckInfoROM",       number: 171,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
  //                                      ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
   CheckFbCalib:         {name: "CheckFbCalib",       number: 48,    pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 1, int_3 : 1, min_3 : 0, max_5 :0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
 };
// List of test for GC6 and Optimus
 var g_GC6_optimus =
{
   GpuGc6Test:          {name: "GpuGc6Test",        number: 147,     pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  // CheckGc6EC:          {name: "CheckGc6EC",        number: 188,     pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
  //                                      ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
      Optimus:          {name: "Optimus",        number: 63,     pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}									
  
 };
//List of Memory Tests
var g_MemTests =
{
  FastMatsTest:         {name: "FastMatsTest",       number: 19,    pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {Coverage : 10},int_3 : {Coverage : 10}, int_5 : {Coverage : 10},int_8 : {Coverage : 10},crit : {},mem : {}}},
  CudaL2Mats:           {name: "CudaL2Mats",         number: 154,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  NewCudaMatsTest:      {name: "NewCudaMatsTest",    number: 143,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {Iterations: 10}, int_0 : {Iterations: 5},int_3 : {Iterations: 5}, int_5 : {Iterations: 5},int_8 : {Iterations: 3},crit : {Iterations: 15}}},
  WfMatsMedium:         {name: "WfMatsMedium",       number: 118,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {MaxFbMb : 64}, int_8 : {MaxFbMb : 64},crit : {},mem : {}}},
  I2MTest:              {name: "I2MTest",            number: 205,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
 WfMatsBgStress:        {name: "WfMatsBgStress",     number: 178,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {InnerLoops:1, MaxFbMb:64}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
}

//List of PCI Express Tests
var g_PcieTests =
{
  CpyEngTest:           {name: "CpyEngTest",         number: 100,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  MultiBoardDma:        {name: "MultiBoardDma",      number: 41,    pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  PcieSpeedChange:     {name: "PcieSpeedChange",     number: 30,     pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:   {max_0 : {}, int_0 : {},int_5 : {}, int_8 : {},crit : {},mem : {}}},
 // IntAzaliaLoopback:    {name: "IntAzaliaLoopback",  number: 103,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
 //                                       ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  MMERandomTest:        {name: "MMERandomTest",      number: 150,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  Bar1RemapperTest:     {name: "Bar1RemapperTest",   number: 151,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
}

//List of GLRandom Tests
var g_RandomTests =
{
  Random2dFb:           {name: "Random2dFb",         number: 58,    pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  Random2dNc:           {name: "Random2dNc",         number: 9,     pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  LineTest:             {name: "LineTest",           number: 108,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  PathRender:           {name: "PathRender",         number: 176,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrA8R8G8B8:          {name: "GlrA8R8G8B8",        number: 130,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrR5G6B5:            {name: "GlrR5G6B5",          number: 131,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrFsaa2x:            {name: "GlrFsaa2x",          number: 132,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrFsaa4x:            {name: "GlrFsaa4x",          number: 133,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrMrtRgbU:           {name: "GlrMrtRgbU",         number: 135,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrMrtRgbF:           {name: "GlrMrtRgbF",         number: 136,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrY8:                {name: "GlrY8",              number: 137,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrFsaa8x:            {name: "GlrFsaa8x",          number: 138,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrA8R8G8B8Sys:       {name: "GlrA8R8G8B8Sys",     number: 148,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaRandom:           {name: "CudaRandom",         number: 119,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrLayered:           {name: "GlrLayered",         number: 231,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  MsAAPR:               {name: "MsAAPR",             number: 287,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLPRTir:              {name: "GLPRTir",            number: 289,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  FillRectangle:        {name: "FillRectangle",      number: 286,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GlrA8R8G8B8Rppg:      {name: "GlrA8R8G8B8Rppg",    number: 303,   pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":400,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}}										
										
}

//List of GLStress Tests
var g_StressTests =
{
  GLStressZ:            {name: "GLStressZ",          number: 166,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                       ,args:  {max_0 : {LoopMs:5*1000}, int_0 : {LoopMs:5*1000},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLStressDots:         {name: "GLStressDots",       number: 23,    pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLStress:             {name: "GLStress",           number: 2,     pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {RuntimeMs:5*1000}, int_0 : {RuntimeMs:3*1000},int_3 : {RuntimeMs:3*1000},int_5 : {RuntimeMs:3*1000},int_8 : {RuntimeMs:3*1000},crit : {},mem : {}}},
  GLStressPulse:        {name: "GLStressPulse",      number: 92,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaStress2:          {name: "CudaStress2",        number: 198,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackSgemm:     {name: "CudaLinpackSgemm",   number: 200,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {RuntimeMs:10*1000}, int_0 : {RuntimeMs:5*1000},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackPulseSP:   {name: "CudaLinpackPulseSP", number: 296,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {RuntimeMs:5*1000}, int_0 : {RuntimeMs:5*1000},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackHgemm:     {name: "CudaLinpackHgemm",   number: 210,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {RuntimeMs:5*1000}, int_0 : {RuntimeMs:5*1000},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackPulseHP:   {name: "CudaLinpackPulseHP", number: 211,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {RuntimeMs:5*1000}, int_0 : {RuntimeMs:5*1000},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackIgemm:     {name: "CudaLinpackIgemm",   number: 212,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  CudaLinpackPulseIP:   {name: "CudaLinpackPulseIP", number: 213,   pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},  
  GLPowerStress:        {name: "GLPowerStress",      number: 153,   pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {LoopMs:5*1000}, int_0 : {LoopMs:5*1000},int_3 : {LoopMs:5*1000},int_5 : {LoopMs:5*1000},int_8 : {LoopMs:5*1000},crit : {},mem : {}}},
  CudaRadixSortTest:    {name: "CudaRadixSortTest",  number: 185,   pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLRandomCtxSw:        {name: "GLRandomCtxSw",      number: 54,    pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {"TestConfiguration":{"Loops":100,"StartLoop":0}},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLComputeTest:        {name: "GLComputeTest",      number: 201,   pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {"TestConfiguration":{"Loops":2,"StartLoop":0}}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLCombustTest:        {name: "GLCombustTest",      number: 172,   pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  GLInfernoTest:        {name: "GLInfernoTest",      number: 222,   pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
  									
}

//List of Display Tests
var g_DisplayTests =
{
  DispClkSwitch:        {name: "DispClkSwitch",  number: 245,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                       ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  EvoCurs:              {name: "EvoCurs",        number: 4,      pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  EvoSor:               {name: "EvoSor",         number: 11,     pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  DispClkIntersect:     {name: "DispClkIntersect",  number: 302,    pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  EvoOvrl:              {name: "EvoOvrl",        number: 7,      pstates: {max_0 : 0, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
}

//List of Video Tests
var g_VideoTests =
{
 
  NVDECTest:            {name: "NVDECTest",      number: 277,    pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_3 : 0, int_3 : 0, min_3 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
  NVENCTest:            {name: "NVENCTest",      number: 278,    pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_3 : 0, int_3 : 1, min_3 : 0, max_5 : 1, int_5 : 1, min_5 : 0, max_8 : 0, int_8 : 1, min_8 : 0, crit: 0, mem: 0}
                                        ,args:  {max_0 : {}, int_0 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
}

//Tests which are run in foreground when doing Perf Switching
var g_Switching =
{
  //Memory tests for jumping
  WfMatsMedium:         {name: "WfMatsMedium", number: 118, skip: false, args: {MaxFbMb : 64}},

  //PCIE tests for jumping
  MMERandomTest:        {name: "MMERandomTest", number: 150, skip: false, args: {}},
  Bar1RemapperTest:     {name: "Bar1RemapperTest", number: 151, skip: false, args: {}},

  //Random tests for jumping
  Random2dFb:           {name: "Random2dFb", number: 58, skip: false, args: {}},
  Random2dNc:           {name: "Random2dNc", number: 9, skip: false, args: {}},
  LineTest:             {name: "LineTest", number: 108, skip: false, args: {}},
  GlrA8R8G8B8:          {name: "GlrA8R8G8B8", number: 130, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrR5G6B5:            {name: "GlrR5G6B5", number: 131, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrFsaa2x:            {name: "GlrFsaa2x", number: 132, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrFsaa4x:            {name: "GlrFsaa4x", number: 133, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrMrtRgbU:           {name: "GlrMrtRgbU", number: 135, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrMrtRgbF:           {name: "GlrMrtRgbF", number: 136, skip: false, args: {"TestConfiguration":{"Loops":200,"StartLoop":0}}},
  GlrY8:                {name: "GlrY8", number: 137, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrFsaa8x:            {name: "GlrFsaa8x", number: 138, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  GlrA8R8G8B8Sys:       {name: "GlrA8R8G8B8Sys", number: 148, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
  
  //Stress Tests for jumping
  GLStressZ:            {name: "GLStressZ", number: 166, skip: false, args: {LoopMs:4*1000}},
  GLStress:             {name: "GLStress", number: 2, skip: false, args: {LoopMs:5*1000}},
  GLStressPulse:        {name: "GLStressPulse", number: 92, skip: false, args: {}},
  CudaStress2:          {name: "CudaStress2", number: 198, skip: false, args: {}},
  GLPowerStress:        {name: "GLPowerStress", number: 153, skip: false, args: {LoopMs:5*1000}},
  GLRandomCtxSw:        {name: "GLRandomCtxSw", number: 54, skip: false, args: {"TestConfiguration":{"Loops":100,"StartLoop":0}}},
   WfMatsMedium:        {name: " WfMatsMedium", number: 118, skip: false, args: {MaxFbMb : 64}}
  
 }

//Tests which are run in foreground when doing Perf Sweep
var g_Sweep =
{
  //Random tests for sweeping
  GlrR5G6B5:            {name: "GlrR5G6B5", number: 131, skip: false, args: {}},
  CudaRandom:           {name: "CudaRandom", number: 119, skip: false, args: {}},
  GLStress:             {name: "GLStress", number: 2, skip: false, args: {LoopMs:5*1000}}
}

//Tests which are run in foreground when doing Perf Sweep for P5
var g_Sweep_p5 =
{
  //Stress Tests for sweeping
  GLStress:             {name: "GLStress", number: 2, skip: false, args: {LoopMs:5*1000}}
}

//***************************************************
// Section 3 - Execution Script
//***************************************************

function userSpec(spec)
{
  var subdev = GpuDevMgr.GetFirstGpu();  
  spec.TestMode = (1<<3); // TM_MFG_BOARD2

  // N17E-Gx PciDeviceId list
  var N17EGxPciDeviceIdList = [7072, 7136, 7073, 7137, 7200, 7264] // = N17E-G3/G2/G1

  if (N17EGxPciDeviceIdList.indexOf(subdev.PciDeviceId) >= 0)
  {
    Out.Printf(Out.PriHigh, "\n Device in N17EGxPciDeviceIdList \n");
    updateTestConditionsForN17EGx();
  }
  else
  {
    Out.Printf(Out.PriHigh, "\n Device not in N17EGxPciDeviceIdList \n");
  }

  //Run Static Inflection Points
  for (var i = 0; i < g_InflPt.length; i++)
  {
    var strStaticPoint = Parse_VFPoint(g_InflPt[i].PStateNum, g_InflPt[i].LocationStr);
    spec.AddTest("SetPState", { PerfTable: g_InflPt, PerfTableIdx: i});
    runAllTests(spec,strStaticPoint);
  }

  //Run Perf Switching Tests
  runPerfSwitch(spec, g_Switching, g_Switch_Params);
  runPerfSwitch(spec, g_Sweep, g_Sweep_Params);
  runPerfSwitch(spec, g_Sweep_p5, g_Sweep_Params_p5);

   
}

//***************************************************
// Section 4 - Support Functions
// DO NOT MODIFY THIS SECTION
//***************************************************

// Function which runs all the Tests
function runAllTests(spec,pstate)
{
  // Run All Tests in different category based on pre-decided order
  runTests(spec, g_InitialTests,pstate);
  runTests(spec, g_MemTests,pstate);
  runTests(spec, g_PcieTests,pstate);
  runTests(spec, g_RandomTests,pstate);
  runTests(spec, g_StressTests,pstate);
  runTests(spec, g_DisplayTests,pstate);
  runTests(spec, g_VideoTests,pstate);
  runTests(spec, g_GC6_optimus,pstate);
}

// Function to run each Test individually
function runTests(spec, g_Tests, pstate)
{
    var key;

    for(key in g_Tests)
    {
    if(g_Tests[key].pstates[pstate])
        {
			spec.AddTest(g_Tests[key].name, g_Tests[key].args[pstate]);
        }
    }
}

// Function for running Test 145 - Perf Switch/Sweep Tests
function runPerfSwitch(spec, g_Tests, g_Params)
{
    var key;

    for(key in g_Tests)
    {
        if(g_Tests[key].skip == false)
        {
            spec.AddTest("PerfSwitch",
                {
                    FgTestNum: g_Tests[key].number,
					FgTestArgs: g_Tests[key].args,
                    UseInflectionPts: g_Params.UseInflectionPts,
                    UserPStates: g_Params.UserPStates,
                    PerfSpecFile: g_Params.PerfSpecFile,
                    PerfSweepTableName: g_Params.PerfSweepTableName,
                    PerfPointTableName: g_Params.PerfPointTableName,
                    PerfJumps: g_Params.PerfJumps,
                    PerfSweep: g_Params.PerfSweep,
                    PerfSweepTimeMs: g_Params.PerfSweepTimeMs,
                    PerfPointTimingFP: g_Params.PerfPointTimingFP,
                    Verbose: g_Params.Verbose
                }
            );
        }
    }
}

// Function for parsing the VF point into a string
function Parse_VFPoint(intPState, strInflection)
{
  switch (intPState)
  {
    case 0:
      switch (strInflection)
      {
        case "max":
          return "max_0";
        case "mid":
          return "mid_0";
        case "nom":
          return "nom_0";
        case "intersect":
          return "int_0";
        case "min":
          return "min_0";
      }
	  case 3:
      switch (strInflection)
      {
        case "max":
          return "max_3";
        case "mid":
          return "mid_3";
        case "nom":
          return "nom_3";
        case "intersect":
          return "int_3";
        case "min":
          return "min_3";
      }
    case 5:
      switch (strInflection)
      {
        case "max":
          return "max_5";
        case "mid":
          return "mid_5";
        case "nom":
          return "nom_5";
        case "intersect":
          return "int_5";
        case "min":
          return "min_5";
      }
    case 8:
      switch (strInflection)
      {
        case "max":
          return "max_8";
        case "mid":
          return "mid_8";
        case "nom":
          return "nom_8";
        case "intersect":
          return "int_8";
        case "min":
          return "min_8";
      }
  }
  return "failed";
}

/*
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    NBMFG SPEC : END
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*/



/*
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    OQA SPEC : START
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
*/
//------------------------------------------------------------------------------
function oqaSpec(testList)
{
    testList.TestMode = (1<<3); // TM_MFG_BOARD2
    testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"intersect"}});
    addBoardMfgTestsOnePState(testList);
}

//------------------------------------------------------------------------------
function addBoardMfgTestsOnePState(testList)          // (TestList)
{
    testList.AddTests([
        "CheckConfig"
        //,"CheckInfoROM"
        ,"I2CTest"
        ,"I2cDcbSanityTest"
        ,"ValidSkuCheck"
        ,"ValidSkuCheck2"
        ,"CheckThermalSanity"
        //,["CheckFanSanity", { OnlySpinCheck: true } ]
        ,"CheckPwrSensors"
        ,"CheckHDCP"
        ,"GpuPllLockTest"
        ,["WfMatsMedium", {CpuTestBytes: 6*1024*1024, MaxFbMb: 0}]
        ,["PcieSpeedChange", setLoops(50)]
        ,["PStateTest",  setLoops(512)]
        ,"PerfSwitch"
        //,"IntAzaliaLoopback"
        ,["GLStressPulse", {"LoopMs" : 2000}]
        ,["GLStress",      {"LoopMs" : 2000}]
        ,"CheckOvertemp"
        ,"CheckFbCalib"
        ,"FastMatsTest"
        ,["CudaRandom", setLoops(15*75)]
        ]);
    testList.AddTestsWithParallelGroup(PG_DISPLAY, [
        ["EvoCurs", {TestConfiguration: {Loops: 5}}]
        ]);
    testList.AddTestsWithParallelGroup(PG_GRAPHICS, [
        "GlrA8R8G8B8"
        ]);
    testList.AddTests([
        "CudaLinpackSgemm"
        ,"NVDECTest"
        ,["KFuseSanity", setLoops(1)]
        ,"Optimus"
        ]);
}

//%%%%%%%%%%%%%%%%%%%% OQA SPEC : END %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    

//%%%%%%%%%%%%%%%%%%%%%%%%%%%%% GC6 Start %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
//%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% 


function gc6_validation(testList, perfPoints/*unused*/)
{
    testList.TestMode = 8;
    testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"intersect"}});
    testList.AddTests([

        ["GpuGc6Test", {"PrintStats" : true, "PrintSummary" : true}]

        ]);
    
    testList.AddTest("SetPState", { InfPts : {PStateNum: 5, LocationStr:"intersect"}});
    testList.AddTests([

        ["GpuGc6Test", {"PrintStats" : true, "PrintSummary" : true}]
       
         
        ]);
    testList.AddTest("SetPState", { InfPts : {PStateNum: 8, LocationStr:"intersect"}});
    testList.AddTests([

        ["GpuGc6Test", {"PrintStats" : true, "PrintSummary" : true}]
       
         
        ]);
}

//%%%%%%%%%%%%%%%%%%%%%%  GC6 SPEC : END   %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
   

//%%%%%%%%%%%%%%%%%%%%%%  Optimus validation: START  %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
//%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%    

function optimus_validation(testList, perfPoints/*unused*/)
{
    testList.TestMode = 2;
    testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"intersect"}});
    testList.AddTests([
        "Optimus"
        ]);
    
    testList.AddTest("SetPState", { InfPts : {PStateNum: 5, LocationStr:"intersect"}});
    testList.AddTests([
        "Optimus"
        ]);
	testList.AddTest("SetPState", { InfPts : {PStateNum: 8, LocationStr:"intersect"}});
	testList.AddTests([
        "Optimus"
        ]);
}

//%%%%%%%%%%%%%%%%%%%%%   Optimus validation: END   %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    

//%%%%%%%%%%%%%%%%%%%%%%%%  Memory Qual : START  %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
   
function mem_validation(testList, perfPoints/*unused*/)
{
    testList.TestMode = 2;
	testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"max"}});
    testList.AddTests([
        "GLStress"
        ,"GLStressPulse"
		,"GLStress"
		,"GLPowerStress"
		,"NewWfMats"
		,"NewWfMatsNarrow"
		,"WfMatsMedium"
		,"WfMatsBgStress"
        ]);
	testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"intersect"}});
    testList.AddTests([
        "GLStress"
        ,"GLStressPulse"
		,"GLStress"
		,"GLPowerStress"
		,"NewWfMats"
		,"NewWfMatsNarrow"
		,"WfMatsMedium"
		,"WfMatsBgStress"
        ]);
        
    testList.AddTest("SetPState", { InfPts : {PStateNum: 5, LocationStr:"intersect"}});
    testList.AddTests([
        "GLStress"
        ,"GLStressPulse"
		,"GLStress"
		,"GLPowerStress"
		,"NewWfMats"
		,"NewWfMatsNarrow"
		,"WfMatsMedium"
		,"WfMatsBgStress"
        ]);
	testList.AddTest("SetPState", { InfPts : {PStateNum: 8, LocationStr:"intersect"}});
    testList.AddTests([
        "GLStress"
        ,"GLStressPulse"
		,"GLStress"
		,"GLPowerStress"
		,"NewWfMats"
		,"NewWfMatsNarrow"
		,"WfMatsMedium"
		,"WfMatsBgStress"
        ]);		
}

//%%%%%%%%%%%%%%%%%%%%%  Memory Qual : END  %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    

//%%%%%%%%%%%%%%%%%%%%%%% Display Validation : START %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
function display_validation(testList, perfPoints/*unused*/)
{
    testList.TestMode = 2;
    testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"max"}});
    testList.AddTests([
        "DispClkStatic"
        ,"EvoSor"
        ,"EvoCurs"
        ,"EvoOvrl"
        ,"NVDECTest"
        ,"DispClkIntersect"
        ]);
    testList.AddTest("SetPState", { InfPts : {PStateNum: 0, LocationStr:"intersect"}});
    testList.AddTests([
        "DispClkStatic"
        ,"EvoSor"
        ,"EvoCurs"
        ,"EvoOvrl"
        ,"NVDECTest"
        ,"DispClkIntersect"
        ]);
    testList.AddTest("SetPState", { InfPts : {PStateNum: 5, LocationStr:"intersect"}});
    testList.AddTests([
        "DispClkStatic"
        ,"EvoSor"
        ,"EvoCurs"
        ,"EvoOvrl"
        ,"NVDECTest"
        ,"DispClkIntersect"
        ]);
    testList.AddTest("SetPState", { InfPts : {PStateNum: 8, LocationStr:"intersect"}});
    testList.AddTests([
        "DispClkStatic"
        ,"EvoSor"
        ,"EvoCurs"
        ,"EvoOvrl"
        ,"NVDECTest"
        ,"DispClkIntersect"
        ]);
}

//%%%%%%%%%%%%%%%%%%%%%%%%% Display Validation : END %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
