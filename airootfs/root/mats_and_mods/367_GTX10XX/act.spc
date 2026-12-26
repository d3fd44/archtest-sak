g_TestMode = 8;
function userSpec(spec)
{
    spec.TestMode = 16;
    spec.AddTests(
    [
       [ "SetPState", {"InfPts": {"PStateNum": 0,"LocationStr": "tdp","InflectionPt": 2}}]
       ,[ "GLStressPulse", {"LoopMs": 5000}]
    ]);
}
