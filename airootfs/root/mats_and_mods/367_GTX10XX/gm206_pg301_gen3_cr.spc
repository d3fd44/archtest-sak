/*
-----------------------------------------------------------------------------
PG301 Control Run Script - CS System

Created: 		December 2, 2014
Last Edited: 	December 2, 2014

Sections

1 - Test Conditions:
Where we determine which VF points to run. It includes critical points where
we test intermediate points that are interesting (determined by CS-System)
and inflection points that we are interested in.

2 - Test List and Arguments:
Test module definitions and arguements. We can define which VF points to run
on which tests. We can also define test arguments for each VF point.

3 - Execution Script:
Top level execution code. This is where the code is actually read and executed.
It is split into 3 sub sections: inflection points (static), interesting points
(static), and inflection points (jumping)

4 - Function Definitions:
This is where the functions that are used within the execution script are
defined. These should NOT be modified except by the script owner.

Additional Notes:

-Ensure max is defined in your vbios if you want to use the keyword
-Work with the correlation/system leads to figure out what interesting points
should be
-Critical points test run stress tests *only* by default
-P1.intersect runs mem/stress tests *only* by default
-----------------------------------------------------------------------------
*/

g_TestMode = 16;


//***************************************************
// Section 1 - Test Conditions
//***************************************************

//Define Inflection Points for static testing
g_InflPt =
[
	{PStateNum: 0, LocationStr: "max",
        Clks: [{Domain: Gpu.ClkM, FreqHz: 3575000000}]},
	{PStateNum: 0, LocationStr: "nom",
		Clks: [{Domain: Gpu.ClkDisp, FreqHz: 1080000000}, {Domain: Gpu.ClkM, FreqHz: 3575000000}]
	},
	{PStateNum: 0, LocationStr: "intersect",
        Clks: [{Domain: Gpu.ClkM, FreqHz: 3575000000}]},
	{PStateNum: 5, LocationStr: "intersect"},
	{PStateNum: 8, LocationStr: "max"}
];

// Parameters for Test 145
g_Switch_Params =
{
    UseInflectionPts: true,
    UserPStates: [0, 5, 8],
    PerfSpecFile: "gm206_pg301_gen3_cr.spc",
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
    UserPStates: [0],
    PerfSpecFile: "gm206_pg301_gen3_cr.spc",
    PerfSweepTableName: "",
    PerfPointTableName: "",
    PerfJumps: false,
    PerfSweep: true,
    PerfSweepTimeMs: "",
    PerfJumpTimeMs: "",
    PerfPointTimingFP: "[[10, 20000, 20000]]",
    Verbose: false
}

g_Sweep_Params_p5 =
{
    UseInflectionPts: false,
    UserPStates: [5],
    PerfSpecFile: "gm206_pg301_gen3_cr.spc",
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

//List of Memory Tests
g_MemTests =
{
	// FastMatsTest:       	{name: "FastMatsTest", 			number: 19, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
  //																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// CudaL2Mats: 			{name: "CudaL2Mats", 			number: 154, 	 	pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// NewCudaMatsTest:    	{name: "NewCudaMatsTest", 		number: 143, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {Iterations: 15}, int_0 : {Iterations: 15}, int_1 : {Iterations: 15},int_5 : {Iterations: 5},max_8 : {Iterations: 3},crit : {Iterations: 15}}},
	// WfMatsMedium:       	{name: "WfMatsMedium", 			number: 118, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	NewWfMatsNarrow:    	{name: "NewWfMatsNarrow", 		number: 180, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// EccFbTest:            	{name: "EccFbTest", 			number: 155, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																		,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// I2MTest:            	{name: "I2MTest", 				number: 205, 	 	pstates: {max_0 : 1, int_0 : 0, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 0, min_5 : 0, max_8 : 0, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// CheckFbCalib:       	{name: "CheckFbCalib", 			number: 48, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 1, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	// MscgMatsTest:       	{name: "MscgMatsTest", 			number: 295, 	 	pstates: {max_0 : 0, int_0 : 0, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
	//																			,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},max_8 : {MaxFbMb : 10, MinSuccessPercent : 10.0 },crit : {},mem : {}}}
}

//List of PCI Express Tests
g_PcieTests =
{
	CpyEngTest:         	{name: "CpyEngTest", 			number: 100, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	MultiBoardDma:			{name: "MultiBoardDma",			number: 41,			pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	PcieSpeedChange:    	{name: "PcieSpeedChange", 		number: 30, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {}, max_8 : {}, int_8 : {},crit : {},mem : {}}},
	IntAzaliaLoopback:  	{name: "IntAzaliaLoopback", 	number: 103, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	MMERandomTest:      	{name: "MMERandomTest", 		number: 150, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}},
	Bar1RemapperTest:   	{name: "Bar1RemapperTest", 		number: 151, 	 	pstates: {max_0 : 1, int_0 : 1, min_0 : 0, max_1 : 0, int_1 : 0, min_1 : 0, max_5 : 0, int_5 : 1, min_5 : 0, max_8 : 1, int_8 : 0, min_8 : 0, crit: 0, mem: 0}
																				,args: 	{max_0 : {}, int_0 : {}, int_1 : {},int_5 : {},int_8 : {},crit : {},mem : {}}}
}

//Tests which are run in foreground when doing Perf Sweep
g_Sweep =
{
	//Random tests for sweeping
	Random2dFb:       		{name: "Random2dFb", number: 58, skip: false, args: {}},
	Random2dNc:       		{name: "Random2dNc", number: 9, skip: false, args: {}},
	LineTest:       		{name: "LineTest", number: 108, skip: false, args: {}},
	GlrA8R8G8B8:            {name: "GlrA8R8G8B8", number: 130, skip: false, args: {}},
	GlrR5G6B5:   	        {name: "GlrR5G6B5", number: 131, skip: false, args: {}},
	GlrFsaa2x:       		{name: "GlrFsaa2x", number: 132, skip: false, args: {}},
	GlrFsaa4x:        		{name: "GlrFsaa4x", number: 133, skip: false, args: {}},
	GlrMrtRgbU:         	{name: "GlrMrtRgbU", number: 135, skip: false, args: {}},
	GlrMrtRgbF:         	{name: "GlrMrtRgbF", number: 136, skip: false, args: {}},
	GlrY8:         			{name: "GlrY8", number: 137, skip: false, args: {}},
	GlrFsaa8x:         		{name: "GlrFsaa8x", number: 138, skip: false, args: {}},
	GlrFsaa4v4:         	{name: "GlrFsaa4v4", number: 139, skip: false, args: {}},
	GlrFsaa8v8:         	{name: "GlrFsaa8v8", number: 140, skip: false, args: {}},
	GlrFsaa8v24:        	{name: "GlrFsaa8v24", number: 141, skip: false, args: {}},
	GlrA8R8G8B8Sys:       	{name: "GlrA8R8G8B8Sys", number: 148, skip: false, args: {}},
	CudaRandom:        		{name: "CudaRandom", number: 119, skip: false, args: {}},

	//Stress Tests for sweeping
	GLStressZ:   			{name: "GLStressZ", number: 166, skip: false, args: {}},
	GLStress:               {name: "GLStress", number: 2, skip: false, args: {}},
	GLStressPulse:          {name: "GLStressPulse", number: 92, skip: false, args: {}},
	CudaStress2:   			{name: "CudaStress2", number: 198, skip: false, args: {}},
	GLRandomCtxSw:        	{name: "GLRandomCtxSw", number: 54, skip: false, args: {}}
}

//Tests which are run in foreground when doing Perf Sweep for P5
g_Sweep_p5 =
{
	//Stress Tests for sweeping
	GLStress:               {name: "GLStress", number: 2, skip: false, args: {}}
}
//***************************************************
// Section 3 - Execution Script
//***************************************************

function userSpec(spec)
{
	spec.TestMode = 16; // TM_MFG_BOARD2

	//Run Static Inflection Points
	for (var i = 0; i < g_InflPt.length; i++)
	{
		var strStaticPoint = Parse_VFPoint(g_InflPt[i].PStateNum, g_InflPt[i].LocationStr);
		spec.AddTest("SetPState", { PerfTable: g_InflPt, PerfTableIdx: i});
		runAllTests(spec,strStaticPoint);
	}

    //Run Perf Switching Tests
	// runPerfSwitch(spec, g_Switching, g_Switch_Params);
	// runPerfSwitch(spec, g_Sweep, g_Sweep_Params);
	// runPerfSwitch(spec, g_Sweep_p5, g_Sweep_Params_p5);

}

//***************************************************
// Section 4 - Support Functions
// DO NOT MODIFY THIS SECTION
//***************************************************

// Function which runs all the Tests
function runAllTests(spec,pstate)
{
	// Run All Tests in different category based on pre-decided order
	//runTests(spec, g_InitialTests,pstate);
	runTests(spec, g_MemTests,pstate);
	runTests(spec, g_PcieTests,pstate);
	//runTests(spec, g_RandomTests,pstate);
	//runTests(spec, g_StressTests,pstate);
	//runTests(spec, g_DisplayTests,pstate);
	//runTests(spec, g_VideoTests,pstate);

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
		case 1:
			switch (strInflection)
			{
				case "max":
					return "max_1";
				case "mid":
					return "mid_1";
				case "nom":
					return "nom_1";
				case "intersect":
					return "int_1";
				case "min":
					return "min_1";
			}
		case 2:
			switch (strInflection)
			{
				case "max":
					return "max_2";
				case "mid":
					return "mid_2";
				case "nom":
					return "nom_2";
				case "intersect":
					return "int_2";
				case "min":
					return "min_2";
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

/*File History
8/1/2012 - Initial draft submitted to P4
10/4/2012 - Adding perfsweep
1/3/2013 - Fix for switching args added
1/22/2013 - Moving T154 from initial module to memory.
3/14/2013 - Enhanced to support P2 which tests different FBVDDQ
6/12/2013 - Adding P5 sweeping test and P1 jumping to enhance T145
2/11/2014 - Update T132, T133 and T102
5/5/2014 -  change the pstate 8.int to p8.max. Updating display test list:
P0.max –> T102
P0.nom @ 1080 Dispclk -> T4/7/11 : need to add one extra infl point in the spec file
P0.int -> T4/7/11
P8.max -> T4/7/11

*/
