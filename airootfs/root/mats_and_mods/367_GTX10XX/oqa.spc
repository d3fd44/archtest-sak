/*
 * NVIDIA_COPYRIGHT_BEGIN
 *
 * Copyright 2010-2014, 2017 by NVIDIA Corporation.  All rights reserved.  All
 * information contained herein is proprietary and confidential to NVIDIA
 * Corporation.  Any use, reproduction, or disclosure without the written
 * permission of NVIDIA Corporation is prohibited.
 *
 * NVIDIA_COPYRIGHT_END
 */

AddFileId(Out.PriNormal, "$Id: //sw/rel/gpu_drv/r367/r367_00/diag/mods/gpu/js/oqa.spc#6 $");

// Set the test mode here as well.  The test mode can be used to filter prints
// in the informational header and needs to be set before addModsGpuTests is
// called
g_TestMode = (1<<0); // TM_OQA

//------------------------------------------------------------------------------
// OQA (Outgoing Quality Assurance) is the quick test run by systems assemblers.
//
// We will run only a few tests, with reduced duration, at only one pstate.
//------------------------------------------------------------------------------
function addModsGpuTests(testList, PerfPtList)
{    
    testList.TestMode = (1<<0); // TM_OQA
    
    testList.AddTest("SetPState", { InfPts : PerfPtList[0] });

    testList.AddTests([
        "CheckConfig"
        ,"CheckClocks"
        ,"CheckInfoROM"
        ,"I2CTest"
        ,"I2cDcbSanityTest"
        ,"ValidSkuCheck2"
        ,["FastMatsTest", { Coverage : 1 }]
        ,"NVDECTest"
        ,"PcieSpeedChange"
        ,["Random2dFb",     setLoops(5*200)]
        ,["GLStress",     { RuntimeMs: 2000 }]
        ,["GlrA8R8G8B8",    setLoops(10*20)]
        ,["Elpg",           setLoops(16)]
        ,["NewCudaMatsTest",setIterations(15)]
        ,["CudaLinpackSgemm",setLoops(100)]
        ,["CudaRandom",     setLoops(15*75)]
        ,"CudaL2Mats"
        ]);
}
