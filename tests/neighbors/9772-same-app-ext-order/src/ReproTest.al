codeunit 50770 "ALR Same App TableExt Repro"
{
    // BC 28.1 (bc281w1, 2026-11-30): two table extensions of one app that both declare OnAfterValidate on
    // Reason Code.Description both run, in ascending object id: 50700 "ALR Reason Ext Z" then 50701 "ALR Reason Ext A"
    // gives 'ZA'. With the ids swapped BC gave 'AZ', so object names and file names play no part.
    // AL Runner 3.0.0-alpha.15+edge.20261124 refuses every test that validates the field when name order and
    // Here "Reason Code" is a stand-in table of another app (deps/reason-app), so the run stays in the neighbor memory cap.
    // id order disagree (as here): "more than one table extension declares OnBeforeValidate or OnAfterValidate
    // for it (their order is not pinned)". When they agree it runs the tests and they pass.
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure BothTriggersRun_OrderIrrelevant()
    var
        ReasonCode: Record "Reason Code";
    begin
        NewReasonCode(ReasonCode, 'ALR-TE1');

        ReasonCode.Validate(Description, 'x');

        Assert.IsTrue(ReasonCode."ALR Mark Z", 'trigger of tableextension 50700 ran');
        Assert.IsTrue(ReasonCode."ALR Mark A", 'trigger of tableextension 50701 ran');
    end;

    [Test]
    procedure TriggerOrder()
    var
        ReasonCode: Record "Reason Code";
    begin
        NewReasonCode(ReasonCode, 'ALR-TE2');

        ReasonCode.Validate(Description, 'x');

        Assert.AreEqual('ZA', ReasonCode."ALR Trace", 'order of the two OnAfterValidate triggers');
    end;

    local procedure NewReasonCode(var ReasonCode: Record "Reason Code"; NewCode: Code[10])
    begin
        ReasonCode.Init();
        ReasonCode.Code := NewCode;
        ReasonCode.Insert();
    end;
}
