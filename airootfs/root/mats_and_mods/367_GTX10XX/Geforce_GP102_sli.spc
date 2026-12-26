g_SpecArgs = "";
g_TestMode = 8; // TM_MFG_BOARD2

function userSpec(testList, perfPoints/*unused*/)
{
    var disp_810 =
    {
        LocationStr:"intersect",
        IntersectSettings:
        [{
            Type: PerfConst.INTERSECT_VOLTFREQUENCY,
            VoltageDomain:"nvvdd",
            FrequencyClkDomain:Gpu.ClkDisp,
            FrequencyKHz: 810000
        }]
    };
    	
	var disp_1325 =
    {
        LocationStr:"intersect",
        IntersectSettings:
        [{
            Type: PerfConst.INTERSECT_VOLTFREQUENCY,
            VoltageDomain:"nvvdd",
            FrequencyClkDomain:Gpu.ClkDisp,
            FrequencyKHz: 1325000
        }]
    };
	
	    
    testList.TestMode = 8;
    testList.AddTests(
    [
       [ "SetPState", {"InfPts":disp_810}]
      ,[ "EvoSli", {"PixelClock":680000000}]
      ,[ "SetPState", {"InfPts":disp_810}]
      ,[ "EvoSli", {"PixelClock":680000000, "OverrideMasterSubdevPinset":1}]
      ,[ "SetPState", {"InfPts":disp_1325}]
      ,[ "EvoSli", {"PixelClock":1323000000, "UseDualSST":1, "TestDualMio":1}]
    ]);
}
