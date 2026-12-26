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

AddFileId(Out.PriNormal, "$Id: //sw/rel/gpu_drv/r367/r367_00/diag/mods/gpu/js/mfg.spc#12 $");

// Set the test mode here as well.  The test mode can be used to filter prints
// in the informational header and needs to be set before addModsGpuTests is
// called
g_TestMode = (1<<3); // TM_MFG_BOARD2


//------------------------------------------------------------------------------
function addModsGpuTests(testList, PerfPtList)
{    
    testList.TestMode = (1<<3); // TM_MFG_BOARD2
    
    var goldenGeneration = false; 
    if (Golden.Store == Golden.Action)
    {
        // Do just one pstate for gpugen.js.
        PerfPtList = PerfPtList.slice(0,1);
        goldenGeneration = true;
    }

    for (var i = 0; i < PerfPtList.length; i++)
    {
        testList.AddTest("SetPState", { InfPts : PerfPtList[i] });
        
        addBoardMfgTestsOnePState(testList, i, PerfPtList, goldenGeneration);
    }
    
    // Override test duration of optional tests (must use -add to run these):
    testList.AddTestsArgs([
        ["PcieLinkTest",        setLoops(256)]
        ,["CudaMatsTest",       setIterations(50)]
        ,["CudaColumnTest",     setIterations(5)]
        ,["HdmiCrcTest",        {"MaxRetries" : 2}]
        ,["NewWfMats",          {"CpuTestBytes" : 1*1024*1024}] 
        ,["NewWfMatsShort",     {"CpuTestBytes" : 1*1024*1024}] 
        ,["NewWfMatsBusTest",   {"CpuTestBytes" : 1*1024*1024}] 
        ,["NewWfMatsMemToMem",  {"CpuTestBytes" : 1*1024*1024}]         
        ]);
}

//------------------------------------------------------------------------------
function addBoardMfgTestsOnePState
(
    testList          // (TestList)
    ,pStateIdx        // (integer) how many pstates we've tested already
    ,perfPts
    ,goldenGeneration
)
{
    var perfPt = perfPts[pStateIdx];
    var pStateNr = perfPt.PStateNum;
    var pStateMaxIdx = 0; // index of perf point w/ the highest perf (hardcoded as 0)

    var isFirst = (0 == pStateIdx);
    var isLast = (perfPts.length-1 == pStateIdx);
    var isMax = (pStateIdx == pStateMaxIdx);
    var isIntersect = (perfPt.LocationStr === "intersect");

    var glrTestArgs;
    var glrTestArgsShort;
    if (isMax)
    {
        // A frame is 20 loops.
        // Goldens end after 40 frames.
        // At first PerfPoint (P0.max) run frames 0 to 19.
        glrTestArgs = scaleLoops(40*20, 20, 0.5, 0, goldenGeneration);

        // For 4x and 8x FSAA, fewer frames to save test time.
        glrTestArgsShort = scaleLoops(20*20, 20, .75, 0, goldenGeneration);
    }
    else
    {
        // All subsequent PerfPoints run one frame starting with 20.
        // Wrap back to frame 0 if we have too many PerfPoints.
        glrTestArgs = scaleLoops(40*20, 20, 1/40, pStateIdx, goldenGeneration);

        // All subsequent PerfPoints run one frame starting with 10.
        glrTestArgsShort = scaleLoops(20*20, 20, 1/20, pStateIdx, goldenGeneration);
    }
    
    if (isFirst)
    {
        testList.AddTests([
            "CheckConfig"
			,"CheckClocks"
            ,"CheckInfoROM"
            ,"I2CTest"
            ,"I2cDcbSanityTest"
            ,"ValidSkuCheck"
            ,"ValidSkuCheck2"
            ,"FuseCheck"
            ,"CheckThermalSanity"
            ,["CheckFanSanity", { OnlySpinCheck: true } ]
            ,"CheckChil"
            ,"CheckPwrSensors"
            ,"BaseBoostClockTest"
            ,"PowerBalancingTest"
            ,"CheckHDCP"
            ,"GpuPllLockTest"
            ,"CheckGc6EC"
            ]);
    }
    
    if (isMax || isIntersect)
    {
        testList.AddTests([
            ["FastMatsTest", {Coverage: (isMax ? 100 : 4)}]
            ,["WfMatsMedium", {CpuTestBytes: (isMax ? 6*1024*1024 : 512*1024),
                               MaxFbMb: (isMax ? 0 : 64)}]
            ,["NewWfMatsNarrow", {MaxFbMb: 5, InnerLoops: (isMax ? 32 : 4)}]
            ,["MscgMatsTest", { MaxFbMb : 10,
                                BoxHeight : 16,
                                MinSuccessPercent : 10.0 } ]
            ,"CpyEngTest"
            ,"I2MTest"
            ,["MultiBoardDma",  setLoops(5*200)]
            ,"SecTest"
            ,"PcieSpeedChange"
            ]);
    }

    if (isMax)
    {
        testList.AddTests([
            ["PStateTest",  setLoops(512)]
            ,"PerfSwitch"
            ,"NvLinkBwStress"
            ,"NvlbwsBeHammer"
            ]);
    }
    
    if (isMax || isIntersect)
    {
        testList.AddTests([
            "LineTest"
            ,"MSDECTest"
            ,"MSENCTest"
            ]);
    }

    if (isLast)
    {
        testList.AddTests([
            "NVDECTest"
            ]);
    }

    if (isMax)
    {
        testList.AddTests([
            "NVENCTest"
            ,"Sec2"
            ]);
    }

    if (isMax || isIntersect)
    {
        testList.AddTests([
            "AppleGL"
            ]);
    }

    if (isFirst)
    {
        testList.AddTestsWithParallelGroup(PG_DISPLAY, [
            "DispClkStatic"
            ]);
        testList.AddTests([
            "DispClkIntersect" // Can't be run in parallel because it sets its own perf points
            ]);
    }

    if (isMax || isIntersect)
    {
        testList.AddTestsWithParallelGroup(PG_DISPLAY, [
            "EvoSor"
            ,["EvoCurs",       {TestConfiguration: {Loops: (isMax ? 5 : 1)}}]
            ,["EvoOvrl",       {"TestConfiguration" : { "Loops" : (isMax ? 10 : 1) }}]
            ]);
        testList.AddTestsWithParallelGroup(PG_GRAPHICS, [
            ["Random2dFb",     setLoops(10*200)]
            ,"Random2dNc"
            ,["GlrA8R8G8B8",   glrTestArgs]
            ,["GlrFsaa2x",     glrTestArgs]
            ,["GlrFsaa4x",     glrTestArgsShort]
            ,["GlrMrtRgbU",    glrTestArgs]
            ,["GlrMrtRgbF",    glrTestArgs]
            ,["GlrY8",         glrTestArgs]
            ,["GlrR5G6B5",     glrTestArgs]
            ,["GlrFsaa8x",     glrTestArgsShort]
            ,["GlrFsaa4v4",    glrTestArgsShort]
            ,["GlrFsaa8v8",    glrTestArgsShort]
            ,["GlrFsaa8v24",   glrTestArgsShort]
            ,["GlrLayered",    glrTestArgsShort]
            ,["GLComputeTest"]
            ]);
        testList.AddTests([
            ["GlrA8R8G8B8Rppg", glrTestArgs]
            ,["Elpg",           setLoops(16)]
            //,"ElpgVideoStress"
            ,["ElpgGraphicsStress", {LoopMs: (isMax ? 250 : 100)}]
            ,["DeepIdleStress",     {LoopMs: 150}]
            //,["DeepIdleVETest",   setLoops(5)]
            ,["GLStress",      { "LoopMs" : (isMax ? 5000 : 1000)}]
            ,["GLStressPulse", { "LoopMs" : (isMax ? 2000 : 250)}]
            ,["GLRandomCtxSw", glrTestArgs]
            ,["PathRender"]
            ,["MsAAPR"]
            ,["GLPRTir"]
            ,["FillRectangle"]
            ]);
    }

    if (pStateNr > 1)
    {
        testList.AddTests([
            "GpuGc5"
            ]);
    }
   
    if (isMax || isIntersect)
    {
        testList.AddTests([
            ["NewCudaMatsTest", {Iterations: (isMax ? 10 : 1),
                                 MaxFbMb: (isMax ? 0 : 128)}]
            ,["NewCudaMatsStress", {Iterations: (isMax ? 10 : 1),
                                    MaxFbMb: (isMax ? 0 : 128)}]
            //,"CudaBoxTest"
            ,["CudaLrfTest",    setLoops(16 * (isMax ? 8 : 2))]
            ,["CudaGrfTest",    setLoops(16 * (isMax ? 8 : ((pStateNr > 11) ? 1 : 4)))]
            ,["DPStressTest",   setLoops(isMax ? 100 : 6)]
            ,["CudaStress2",    setLoopMs(1000)]
            ,["CudaRandom",     setLoops(15*75)]
            ,["CudaL2Mats",     setIterations((pStateNr > 11) ? 100 : 1000)]
            ,["CudaLinpackDgemm",   { "CheckLoops": 100, TestConfiguration: {Loops: 1000}}]
            ,["CudaLinpackSgemm",   { "CheckLoops":  10, TestConfiguration: {Loops: 100}}]
            ,"CudaXbar"
            ]);
    }

    if (isFirst)
    {
        testList.AddTests([
            "NvlbwsBgPulse"
            ,"CudaNvLinkAtomics"
            ,"IntAzaliaLoopback"
            ]);
    }
    
    if (isMax)
    {
        testList.AddTests([
            ["MMERandomTest",       setLoops(100 * 10)]
            ,["Bar1RemapperTest",   setLoops(5 * 10)]
            ,["TurboCipher",        setLoops(1)]
            ]);
    }
    
    if (isMax || isIntersect)
    {
        testList.AddTests([
            ["EccFbTest",           setLoops(1875)]
            ,["EccL2Test",          setLoops(20000)]
            ,["EccL1Test",          setLoops(20)]
            ,["EccSM",              setLoops(32)]
            ,"EccSMShm"
            ,"EccTex"
            ,"CheckFbCalib"
            ]);
    }

    if (isLast)
    {
        testList.AddTests([
            "CheckOvertemp"
            ,"CheckFanSanity"
            ,["KFuseSanity",    setLoops(1)]
            ,"Optimus"            
            ,["GpuGc6Test", { TestConfiguration: {Loops: 50 }}]
            ,["GpuGcx",     { TestConfiguration: {Loops: 150}}]
            ]);
    }
}
