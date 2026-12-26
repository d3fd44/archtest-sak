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

AddFileId(Out.PriNormal, "$Id$");

// Set the test mode here as well.  The test mode can be used to filter prints
// in the informational header and needs to be set before addModsGpuTests is
// called
g_TestMode = (1<<7); // TM_COMPUTE

//------------------------------------------------------------------------------
// Test specification for creating extended golden values
//
// To run this test spec, execute the following command:
//         "mods gpugen.js -readspec compute.spc -spec ExtGoldenSpec"
//------------------------------------------------------------------------------
function ExtGoldenSpec(testList, PerfPtList /* unused */)
{
    var subdev           = GpuDevMgr.GetGpuSubdeviceByGpuIdx(0);
    var pStates          = new Array;
    subdev.Perf.GetPStates(pStates);
    var firstPState      = Math.min.apply(Math, pStates);
    var perfPt           = { PStateNum : firstPState, LocationStr : "tdp" };
    var pStateZero       = 0;
    var pStateIdx        = 0;
    var isLastPState     = true;
    var testFraction     = 1.0;
    var goldenGeneration = true;

    var DPStressArgs = setLoops(30*1000);
    DPStressArgs.MaxAllowedErrorBits = 24;

    // Override test duration of some tests:
    testList.AddTestsArgs([
        ["CudaRandom", setLoops(60*75*500)]
        ,["GlrA8R8G8B8", setLoops(4800)]
        ,["DPStressTest", DPStressArgs]
        ]);

    testList.AddTest("SetPState", { InfPts : perfPt });

    addComputeTestsOnePState(testList, pStateZero, pStateIdx, isLastPState,
                             testFraction, goldenGeneration, false, false);
}

//------------------------------------------------------------------------------
// Compute is a test suite for functional testing of the "Tesla" product line of
// compute server boards.  It is like engr, but with a more complete list of
// tests (display, audio and Tegra-specific tests are excluded, though) and a
// longer test time on the cuda tests.
//------------------------------------------------------------------------------
function addModsGpuTests(testList, PerfPtList)
{
    testList.TestMode = (1<<7); // TM_COMPUTE

    var goldenGeneration = false; 
    if (Golden.Store == Golden.Action)
    {
        // Do just one pstate for gpugen.js.
        PerfPtList = PerfPtList.slice(0,1);
        goldenGeneration = true;
    }

    for (var i = 0; i < PerfPtList.length; i++)
    {
        var perfPt       = PerfPtList[i];

        testList.AddTest("SetPState", { InfPts : perfPt });

        var isLastPState = (PerfPtList.length-1 == i);
        var testFraction = 1.0;

        addComputeTestsOnePState(testList, perfPt.PStateNum, i, isLastPState, 
                                 testFraction, goldenGeneration, false, false);
    }

    // Override test duration of optional tests (must use -add to run these):
    testList.AddTestsArgs([
        ["PcieLinkTest",    setLoops(512)]
        ]);
}

//------------------------------------------------------------------------------
function addComputeTestsOnePState
(
    testList              // (TestList)
    ,pState               // (integer)  pstate for which tests are being added
    ,pStateIdx            // (integer)  how many pstates we've tested already
    ,isLastPState         // (bool)     if true, add one-time late tests
    ,testFraction         // (float)    fraction of full test time
    ,goldenGeneration     // (bool)     golden generation phase
    ,onlyAddOQATests      // (bool)     if true, add only OQA tests
    ,longDurationRuns     // (bool)     if true, run tests for longer duration
    ,setOfVariants        // (string)   which set of Linpack variants to run,
                          //              e.g., "FCT"
    ,reducePower          // (bool)     if true, run high-power tests for
                          //              only a short time
    ,omitNeverFailTests   // (bool)     whether to add tests that never fail
                          //              on the production line
    ,reduceTemperature    // (bool)     whether to reduce temperature by 
                          ///             using LaunchDelayUs in variants
)
{
    var isFirstPState   = (0 == pStateIdx);
    var isPStateZero    = (0 == pState);
    // assume by default fast double precision floating-point hardware
    // is not present
    // g_hasFastDP and g_hasFastHP are expected to be defined only when this file
    // is used in conjunction with tesla.spc
    var hasFastDP = "undefined" != typeof(g_hasFastDP) && g_hasFastDP;
    var hasFastHP = "undefined" != typeof(g_hasFastHP) && g_hasFastHP;
    var onlyAddComputeTests = "undefined" == typeof(g_hasFastDP);
    var longGLStressRuns = ("undefined" == typeof(g_reduceStress) || !g_reduceStress)
                           && longDurationRuns
                           && isFirstPState
                           && !onlyAddOQATests;

    if (longDurationRuns)
    {
        // Override duration of Linpack tests if indicated
        testList.AddTestsArgs([
            ["CudaLinpackDgemm",    {RuntimeMs: isFirstPState && hasFastDP
                                                ? 2*60*1000 : 15*1000}]
            ,["CudaLinpackPulseDP", {RuntimeMs: isFirstPState && hasFastDP
                                                ? 2*60*1000 : 15*1000}]
            ,["CudaLinpackSgemm",   {RuntimeMs: reducePower
                                                ? 3*1000
                                                : isFirstPState ? 2*60*1000
                                                                : 15*1000}]
            ,["CudaLinpackPulseSP", {RuntimeMs: reducePower
                                                ? 3*1000
                                                : isFirstPState ? 2*60*1000
                                                                : 15*1000}]
            ,["CudaLinpackHgemm",   {RuntimeMs: isFirstPState && hasFastHP
                                                ? 2*60*1000 : 15*1000}]
            ,["CudaLinpackPulseHP", {RuntimeMs: isFirstPState && hasFastHP
                                                ? 2*60*1000 : 15*1000}]
            ,["CudaLinpackIgemm",   {RuntimeMs: reducePower
                                                ? 5*1000
                                                : isFirstPState ? 2*60*1000
                                                                : 15*1000}]
            ,["CudaLinpackPulseIP", {RuntimeMs: reducePower
                                                ? 5*1000
                                                : isFirstPState ? 2*60*1000
                                                                : 15*1000}]
            ]);
    }

    if (reduceTemperature) 
    {
        // Use launchDelayUs to reduce temperature on boards with 
        // non-optimal thermal solution.

        testList.AddTestsArgs([
            ["CudaLinpackSgemm",    {LaunchDelayUs: 600000}]
            ,["CudaLinpackIgemm",   {LaunchDelayUs: 200000}]
            ]);
    }

    if ("undefined" === typeof setOfVariants)
    {
        setOfVariants = "ALL";
    }

    if (isFirstPState)
    {
        testList.AddTests([
            "CheckConfig"
            ,"CheckClocks"
            ,"CheckInfoROM"
            ,"I2CTest"
            ,"I2cDcbSanityTest"  // a HULK license is required to run this test!
            ,"ValidSkuCheck"
            ,"ValidSkuCheck2"
            ,["CheckThermalSanity", onlyAddComputeTests ? {} : {SkipExternal: 1} ]
            ,"CheckFanSanity"
            ,"CheckChil"
            ,"CheckPwrSensors"            
            ,"BaseBoostClockTest"
            ,["PowerBalancingTest", onlyAddComputeTests
                                    ? {} : {testPStateNum: 0, testLocationStr: "min" } ]
            ,["MatsTest", { "Coverage" : 2.0 * testFraction } ]
            ]);
    }

    testList.AddTests([
        "FastMatsTest"
        ,"WfMatsMedium"
        ,"NewWfMatsNarrow"
        ,["MscgMatsTest", { MaxFbMb : 10,
                            BoxHeight : 16,
                            MinSuccessPercent : 10.0 } ]
        ]);

    if (isFirstPState)
    {
        testList.AddTests([
            "GpuPllLockTest"
            ]);
    }

    testList.AddTests([
        ["GpuDmaTest", scaleLoops(100, 1, testFraction, 0, goldenGeneration)]
        ,"CpyEngTest"
        ,"I2MTest"
        ,"MultiBoardDma"
        ,"SecTest"
        ,"PcieSpeedChange"
        ]);

    if (isFirstPState)
    {
        testList.AddTests([
            ["PStateTest",  {"FastPStateChange": false}]
            ,"PerfSwitch"
            ,["NvLinkBwStress", {TestAllGpus: true}]
            ,["NvlbwsBeHammer", {TestAllGpus: true}]
            ,["NvlbwsErrorInjection", {TestAllGpus: true}]
            ]);
    }

    testList.AddTests([
         "Random2dFb"
        ,"Random2dNc"
        ,"LineTest"
        ,"MSDECTest"
        ,"MSENCTest"
        ,"NVDECTest"
        ,"NVDECGCxTest"
        ,"NVENCTest"
        ,"Sec2"
        ,"AppleGL"
        ]);
    testList.AddTestsWithParallelGroup(PG_GRAPHICS, [
         ["GlrA8R8G8B8",   scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa2x",     scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa4x",     scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrMrtRgbU",    scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrMrtRgbF",    scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrY8",         scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrR5G6B5",     scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa8x",     scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa4v4",    scaleLoops(20*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa8v8",    scaleLoops(20*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrFsaa8v24",   scaleLoops(20*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrA8R8G8B8Sys",scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GlrLayered",    scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ,["GLComputeTest"]
        ,["PathRender"]
        ,["MsAAPR"]
        ,["GLPRTir"]
        ,["FillRectangle"]
        ]);

    testList.AddTest("GlrA8R8G8B8GCx", scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration));

    if (5 == pState || 8 == pState)
        testList.AddTest("GlrA8R8G8B8Rppg", scaleLoops(40*20, 20, testFraction, pStateIdx, goldenGeneration));

    if (onlyAddComputeTests)
    {
        testList.AddTest("Elpg");
        testList.AddTest("NewCudaMatsStress");
    }

    testList.AddTests([
        //,"ElpgVideoStress"
        "ElpgGraphicsStress"
        ,"DeepIdleStress"
        //,"DeepIdleVETest"
        ,["GLStress",      scaleLoopMs(longGLStressRuns
                                       ? 2*60*1000
                                       : 15000, testFraction, goldenGeneration)]
        ,["GLStressPulse", scaleLoopMs(longGLStressRuns
                                       ? 2*60*1000
                                       : 5000, testFraction, goldenGeneration)]
        ,["GLRandomCtxSw", scaleLoops(30*20, 20, testFraction, pStateIdx, goldenGeneration)]
        ]);

    if (!onlyAddComputeTests)
    {
        testList.AddTest("GLPowerStress", longGLStressRuns
                                          ? {RuntimeMs: 2*60*1000} : {});
    }
    else if (isFirstPState)
    {
        testList.AddTest("GLPowerStress");
    }

    if (!onlyAddOQATests)
    {
        if (!onlyAddComputeTests)
        {
            testList.AddTestArgs("CudaMatsPatCombi", setIterations(10));
        }
        testList.AddTests([
            // setIterations doesn't work properly if specified
            // with a ternary operator here!
            "CudaMatsPatCombi"
            ]);
    }

    testList.AddTests([
        ["NewCudaMatsTest", setIterations(onlyAddOQATests
                                           ? 2 : onlyAddComputeTests ? 10 : 100)]
        ,["CudaMatsTest",    setIterations(onlyAddOQATests
                                           ? 2 : onlyAddComputeTests ? 20 : 200)]
        ,["CudaLrfTest",     setLoops((onlyAddOQATests ? 1 : 68) * 16)]
        ,["CudaGrfTest",     setLoops((onlyAddOQATests ? 1 : 68) * 16)]
        ,["DPStressTest",    scaleLoops(onlyAddOQATests
                                        ? 6 : onlyAddComputeTests ? 1000 : 2000,
                                        1, testFraction, pStateIdx, goldenGeneration)]
        ]);

    if (onlyAddOQATests || onlyAddComputeTests)
    {
        testList.AddTests([
            "CudaLinpackDgemm"
            ,"CudaLinpackPulseDP"
            ,"CudaLinpackSgemm"
            ,"CudaLinpackPulseSP"
            ,"CudaLinpackHgemm"
            ,"CudaLinpackPulseHP"
            ,"CudaLinpackIgemm"
            ,"CudaLinpackPulseIP"
            ]);
    }
    else
    {
        if (hasFastDP)
        {
            AddLinpackTests(testList, "CudaLinpackDgemm", false, false,
                            setOfVariants);
        }
        else
        {
            testList.AddTests([
                "CudaLinpackDgemm"
                ]);
        }

        testList.AddTests([
            "CudaLinpackPulseDP"
            ]);

        AddLinpackTests(testList, "CudaLinpackSgemm", false, false, setOfVariants);
        testList.AddTests([
            "CudaLinpackPulseSP"
            ,["CudaLinpackPulseSP", {Ksize: 96}]
            ]);

        if (hasFastHP)
        {
            AddLinpackTests(testList, "CudaLinpackHgemm", false, false, setOfVariants);
        }
        else
        {
            testList.AddTests([
                "CudaLinpackHgemm"
                ]);
        }

        testList.AddTests([
           "CudaLinpackPulseHP"
            ]);

        AddLinpackTests(testList, "CudaLinpackIgemm", false, false, setOfVariants);

        testList.AddTests([
            "CudaLinpackPulseIP"
            ]);
    }

    testList.AddTests([
        "CudaDgemmTest"
        ,["CudaStress2", setLoopMs(15000)]
        ,["CudaRandom", scaleLoops(180*75, 75, testFraction, pStateIdx, goldenGeneration)]
        ,"CudaL2Mats"
        ,"CudaXbar"
        ]);

    if (isFirstPState)
    {
        testList.AddTests([
            ["NvlbwsBgPulse", {TestAllGpus: true}]
            ]);
    }

    testList.AddTests([
        "MMERandomTest"
        ,"Bar1RemapperTest"
        ,"TurboCipher"
        ]);

    if (onlyAddComputeTests)
    {
        testList.AddTests([
            // not yet ready for prime time (bug 800106)
            ["EccFbTest", onlyAddComputeTests ? {} : {IntrWaitTimeMs: 2000 } ]
            ]);
    }

    testList.AddTests([
        ["EccL2Test", onlyAddComputeTests ? {} : {IntrWaitTimeMs: 2000 } ]
        ,"EccL1Test"
        ,"EccSM"
        ,"EccSMShm"
        ,"EccTex"
        ,["GLStressDots", longGLStressRuns ? {RuntimeMs: 2*60*1000} : {} ]
        ,"NewWfMatsShort"
        ,"NewWfMats"
        ,"GLStressFbPulse"
        ,"CudaStress"
        ,"CudaBoxTest"
        ,"CudaByteTest"
        ,"GLStressNoFb"
        ,["GLStressZ", onlyAddComputeTests
                       ? scaleLoopMs(5000, testFraction, goldenGeneration)
                       : longGLStressRuns ? {RuntimeMs: 2*60*1000} : {} ]
        ,["HeatStressTest", longGLStressRuns ? {RuntimeMs: 2*60*1000} : {} ]
        ]);

    if (isFirstPState)
    {
        testList.AddTests([
            "CudaMarchTest"
            ,"CudaPatternTest"
            ,"CudaAppleMOD3Test"
            ,"CudaAppleAddrTest"
            ,"CudaAppleKHTest"
            ,["CudaColumnTest", {ColumnInvStep: 0x80000,
                                 Iterations: onlyAddOQATests || onlyAddComputeTests
                                             ? 1 : 5 } ]
            ,"NewWfMatsMemToMem"
            ]);
    }

    testList.AddTests([
        [ "GLInfernoTest", {LoopMs: 15*1000, EndLoopPeriodMs: 60000} ]
        ,"CudaLdgTest"
        ,[ "CudaRadixSortTest", {DirtyExitOnFail: true, TestConfiguration:{TimeoutMs: 80000}} ]
        ]);

    if (isLastPState)
    {
        testList.AddTests([
            "CheckOvertemp"
            ,"CheckFbCalib"
            ,"KFuseSanity"
            ]);

        if (onlyAddComputeTests)
        {
            testList.AddTest("CheckInfoROM", {EccSbeTest:true, EccDbeTest:true});
        }
    }
}

function AddLinpackTests
(
    testList          // (TestList)
  , testName          // (string)   which Linpack test to add
                      //            (e.g., "CudaLinpackSgemm")
  , omitFirstVariant  // (boolean)  whether to add the first significant 
                      //            Linpack variant
  , omitLastVariant   // (boolean)  whether to add the last significant
                      //            Linpack variant
  , setOfTests        // (string)   which set of tests is being run, e.g. "FCT"
  , runTimeMs         // (number)   how long to run each Linpack variant
)
{
    var runTimeSpecified = "undefined" !== typeof runTimeMs && 0 < runTimeMs;

    var testArgsList =
    [
      {Msize: 7168, Nsize: 1024, Ksize: 4096,
        CheckLoops: 2000, TestConfiguration: {Loops : 2000}}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Msize: 22528, Nsize: 22528, Ksize: 22528, Alpha: -1, Beta: 2,
        CheckLoops: 6, TestConfiguration: {Loops : 1}, RequireLargeFB: true}
      ,{Nsize: 128, Ksize: 8}
      // try to mimic old behavior of test 199
      ,{Nsize: 512, Ksize: 8192, Alpha: 0.5, Beta: 0.5,
        CheckLoops: 8, TestConfiguration: {Loops : 32}}
      ,{Nsize: 384, Ksize: 8, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{}
      ,{Nsize: 384, Ksize: 16, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 616, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 56, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 576, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 64, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 128, Ksize: 576, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 384, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 72, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 536, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 400, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 96, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 528, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 384, Ksize: 480, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      ,{Nsize: 128, Ksize: 8, Alpha: -1, Beta: 2,
        CheckLoops: 100000, TestConfiguration: {Loops : 100000}}
      //Following variant will be run with a background test
      ,{}
    ];

    var subDev = new GpuSubdevice (0,0);    
    var FbSize = subDev.FrameBuffer.GraphicsRamAmount;

    var allVariants = [];
    for (var i = 0; i < testArgsList.length; i += 1)
    {
        // If statement below will include all variants without "RequireLargeFB"
        // property. If variant has "RequireLargeFB" property and GPU has greater
        // than or equal to 12GB of frame buffer memory, variant will be added.
        if (!testArgsList[i].hasOwnProperty("RequireLargeFB") || 
            ("CudaLinpackDgemm" != testName &&
            "CudaLinpackSgemm" != testName) ||
            FbSize >= 12e9)
        {
            if(testArgsList[i].hasOwnProperty("RequireLargeFB"))
            {
                delete testArgsList[i].RequireLargeFB;
            }
            allVariants[i] = i;
        }
    }
    // the following table encodes data from the production line on which
    // variants never fail during tesla.spc's functional test (FCT) and
    // extended functional test (EFT); by selecting which variants are run
    // for each of these sets of tests, variants that never fail can be omitted
    // for now, in absence of sufficient production line data, add all variants
    var variants = 
        { "FCT": {"CudaLinpackDgemm": allVariants
                 ,"CudaLinpackSgemm": allVariants
                 ,"CudaLinpackHgemm": allVariants
                 ,"CudaLinpackIgemm": allVariants}
         ,"PG610_FCT_NVVDD_Freq_GB":
                  {"CudaLinpackSgemm": [      1,  2,  3,  4,  5,  6,                     12,
                                                                         20,             25 ]
                  ,"CudaLinpackIgemm": [                                                 
                                         13,                     18,         21,         25 ]}
         ,"PG610_FCT_NVVDD_Volt_GB":
                  {"CudaLinpackSgemm": [ 25 ]
                  ,"CudaLinpackIgemm": [      1,  2,  3,  4,  5,  6,                        
                                         13,                                             25 ]}
         ,"PG414_FCT_NVVDD_Freq_GB": 
                  {"CudaLinpackSgemm": [ 17 ]
                  ,"CudaLinpackIgemm": [ 21 ]}
         ,"PG414_FCT_NVVDD_Volt_GB":
                  {"CudaLinpackSgemm": [                              7,                       
                                                                                         25 ]
                  ,"CudaLinpackIgemm": [ 8 ]}
         ,"PG610_FCT_TDP_Freq_GB":
                  {"CudaLinpackSgemm": [ 25 ]
                  ,"CudaLinpackIgemm": [  0,                                               
                                             13,                                         25 ]}
         ,"PG610_FCT_TDP_Volt_GB":
                  {"CudaLinpackSgemm": [ 25 ]
                  ,"CudaLinpackIgemm": [      1,  2,  3,  4,  5,  6,                          
                                                                                         25 ]}                                             
         ,"PG414_FCT_TDP_Freq_GB": 
                  {"CudaLinpackSgemm": [ ]
                  ,"CudaLinpackIgemm": [ ]}
         ,"PG414_FCT_TDP_Volt_GB":
                  {"CudaLinpackSgemm": [ ]
                  ,"CudaLinpackIgemm": [ ]}
         ,"PG610_FCT_Min_Freq_GB":
                  {"CudaLinpackSgemm": [ 25 ]}
         ,"PG610_FCT_Min_Volt_GB":
                  {"CudaLinpackSgemm": [ 25 ]}
         ,"PG414_FCT_Min_Freq_GB":
                  {"CudaLinpackSgemm": [ ]}
         ,"PG414_FCT_Min_Volt_GB":
                  {"CudaLinpackSgemm": [ 11 ]
                  ,"CudaLinpackIgemm": [ ]}
         ,"PG610_FCT_Max_Volt_GB":
                  {"CudaLinpackSgemm": [ 25 ]
                  ,"CudaLinpackIgemm": [ 25 ]}
         ,"PG414_FCT_Max_Freq_GB":
                  {"CudaLinpackSgemm": [                              7,  8,         10,         
                                                         16,                             25 ]

                  ,"CudaLinpackIgemm": [ 14 ]}
         ,"PG414_FCT_Max_Volt_GB":
                  {"CudaLinpackSgemm": [ ]
                  ,"CudaLinpackIgemm": [ ]}
         ,"PG414_FCT_NVVDDS_Freq_GB":
                  {"CudaLinpackSgemm": [ ]}
         ,"PG414_FCT_NVVDDS_Volt_GB":
                  {"CudaLinpackSgemm": [ ]}
         ,"PG610_FCT_PState_8_Freq_GB":
                  {"CudaLinpackSgemm": [ 0,                                      10, 11,     
                                                 14,     16, 17,         20, 21,         25 ]}
         ,"PG610_FCT_PState_8_Volt_GB":
                  {"CudaLinpackSgemm": [                                                 
                                                                     19,                 25 ]}
         ,"PG414_FCT_PState_8_Freq_GB":
                  {"CudaLinpackSgemm": [                                  8,          10,          
                                                                                         25 ]} 
         ,"PG414_FCT_PState_8_Volt_GB":
                  {"CudaLinpackSgemm": [                                          10,          
                                                                                         25 ]}
         ,"PG610_FCT_Perf_Switch_Volt_GB":
                  {"CudaLinpackSgemm": [ 25 ]
                  ,"CudaLinpackIgemm": [                                                 
                                             13,                             22,         25 ]}
         ,"PG414_FCT_Perf_Switch_Volt_GB":
                  {"CudaLinpackSgemm": [                                                 12,    
                                              14, 15,     17, 18,         21, 22, 23        ]

                  ,"CudaLinpackIgemm": [                                                 
                                              14,                 19, 20,     22, 23        ]}
         ,"EFT_Pulse": 
                 {"CudaLinpackDgemm": allVariants
                 ,"CudaLinpackSgemm": [ 0,
                                                                                         25 ]
                 ,"CudaLinpackHgemm": allVariants
                 ,"CudaLinpackIgemm": [ 0,
                                                                                         25 ]}
         ,"EFT_Stab":
                 {"CudaLinpackDgemm": allVariants
                 ,"CudaLinpackSgemm": [ 0,
                                                                                         25 ]
                 ,"CudaLinpackHgemm": allVariants
                 ,"CudaLinpackIgemm": [ 0,  1,  2,  3,  4,  5,  6,              10, 11,      
                                                                                         25 ]}
        };
    var setOfVariants = "undefined" === typeof setOfTests
                            || "undefined" === typeof variants[setOfTests]
                            || "undefined" === typeof variants[setOfTests][testName]
                            || "ALL" == setOfTests
                        ? allVariants : variants[setOfTests][testName];

    for (var i = 0; i < setOfVariants.length; i += 1)
    {
        var testArgs = {};
        var prop;
        var j = setOfVariants[i];
        for (prop in testArgsList[j])
        {
            if (testArgsList[j].hasOwnProperty(prop)
                && (("CudaLinpackHgemm" != testName
                     && "CudaLinpackPulseHP" != testName
                     && "CudaLinpackIgemm" != testName
                     && "CudaLinpackPulseIP" != testName)
                    || ("Alpha" != prop && "Beta" != prop)))
            {
                if ("object" === typeof(testArgsList[j][prop]))
                {
                    testArgs[prop] = {};
                    CopyObject(testArgs[prop], testArgsList[j][prop]);
                }
                else
                {
                    testArgs[prop] = testArgsList[j][prop];
                }
            }
        }
        if (runTimeSpecified)
        {
            testArgs.RuntimeMs = runTimeMs;
        }

        // the last variant may never fail under certain circumstances (e.g., if
        // it's test 200), so this adds the flexibility to skip it when not needed
        if (testArgsList.length - 1 === j)
        {
            if (!omitLastVariant)
            {
                testList.AddTests(
                [
                  ["StartBgTest", {BgTest: "NewWfMatsCEOnly"}]
                  ,[testName, runTimeSpecified ? {RuntimeMs: runTimeMs} : {}]
                  ,"StopBgTests"
                ]);
            }
        }
        else if (!omitFirstVariant || j > 0)
        {
            testList.AddTest(testName, testArgs);
        }
    }
}
