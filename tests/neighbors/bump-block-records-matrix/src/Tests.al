// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-extension-object
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); cross-app fixtures tests/al-language-tx-* (T holds the tables K0 to K8 and the log, S1 and S2 extend them,
//   ZX (app id below S1, depends on S2) extends K0 and some of K2 to K8, MS (publisher Microsoft, app id between S1 and S2) extends K6)
// Probe: measured on a local BC 27.5, 28.5 and 29.0 service tier (al-runner pull request 10793).
// Facts: one ordered list of the table extensions per table decides every extension trigger of the table: an app is a root of that list when it holds
//   an extension of THIS table, whatever that extension declares (K2: a field only). An app that declares triggers on another table (K1), or that
//   extends nothing (Z of the five-app test), is no root. The walk starts from the roots in ascending app id; the dependencies of an app come before
//   it (ZX has an app id below S1 and depends on S2: S2 ZX S1). The list is the same for the before, the main and the after triggers, for Insert,
//   Modify, Delete, Rename and for the field triggers of Validate; an app that does not declare a trigger is skipped in that trigger's run (K3 to K5,
//   K8). The publisher of an app (Microsoft) does not move it (K6). Two table extensions of one app stand side by side in ascending object id, and
//   the object ids of two apps do not interleave (K7).
//   Every test runs insert, modify, validate, rename and delete on one row of its table and records the trigger log of each statement.
// BC versions: 27, 28, 29

codeunit 51900 "LT TX Matrix Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Root_ZxExtendsOtherTableOnly_K1()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K1";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S1.BI S2.BI S1.I S2.I S1.AI S2.AI');
        Observer.Expect('modify', 'S1.BM S2.BM S1.M S2.M S1.AM S2.AM');
        Observer.Expect('validate', 'S1.BV S2.BV S1.AV S2.AV');
        Observer.Expect('rename', 'S1.BR S2.BR S1.R S2.R S1.AR S2.AR');
        Observer.Expect('delete', 'S1.BD S2.BD S1.D S2.D S1.AD S2.AD');
        Observer.Verify();
    end;

    [Test]
    procedure Root_ZxExtendsTableWithFieldOnly_K2()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K2";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S2.BI S1.BI S2.I S1.I S2.AI S1.AI');
        Observer.Expect('modify', 'S2.BM S1.BM S2.M S1.M S2.AM S1.AM');
        Observer.Expect('validate', 'S2.BV S1.BV S2.AV S1.AV');
        Observer.Expect('rename', 'S2.BR S1.BR S2.R S1.R S2.AR S1.AR');
        Observer.Expect('delete', 'S2.BD S1.BD S2.D S1.D S2.AD S1.AD');
        Observer.Verify();
    end;

    // K2, the insert statement alone: ZX (field only, depends on S2) is no declaring app, yet it moves S2 before S1; the pin of
    // the insert and delete cells has no such app, so the run stays flagged, not clean.
    [Test]
    procedure Root_ZxExtendsTableWithFieldOnly_K2_InsertAlone()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K2";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 11; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Observer.Expect('insert', 'S2.BI S1.BI S2.I S1.I S2.AI S1.AI');
        Observer.Verify();
    end;

    [Test]
    procedure Root_ZxExtendsTableWithFieldOnly_K2_DeleteAlone()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K2";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 12; Row.Name := 'a'; Row.Insert(false); Log.Take();
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('delete', 'S2.BD S1.BD S2.D S1.D S2.AD S1.AD');
        Observer.Verify();
    end;

    [Test]
    procedure Root_ZxDeclaresInsertAndAfterValidate_K3()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K3";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S2.BI S1.BI S2.I ZX.I S1.I S2.AI S1.AI');
        Observer.Expect('modify', 'S2.BM S1.BM S2.M S1.M S2.AM S1.AM');
        Observer.Expect('validate', 'S2.BV S1.BV S2.AV ZX.AV S1.AV');
        Observer.Expect('rename', 'S2.BR S1.BR S2.R S1.R S2.AR S1.AR');
        Observer.Expect('delete', 'S2.BD S1.BD S2.D S1.D S2.AD S1.AD');
        Observer.Verify();
    end;

    [Test]
    procedure Partial_ModifyTriggersSplitOverApps_K4()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K4";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', '');
        Observer.Expect('modify', 'ZX.BM S1.BM S2.M S1.M S2.AM');
        Observer.Expect('validate', '');
        Observer.Expect('rename', '');
        Observer.Expect('delete', '');
        Observer.Verify();
    end;

    [Test]
    procedure Partial_RenameTriggersSplitOverApps_K5()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K5";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', '');
        Observer.Expect('modify', '');
        Observer.Expect('validate', '');
        Observer.Expect('rename', 'S2.BR S2.R S1.R S2.AR ZX.AR');
        Observer.Expect('delete', '');
        Observer.Verify();
    end;

    [Test]
    procedure Publisher_MicrosoftAppBetweenS1AndS2_K6()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K6";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S1.BI MS.BI S2.BI S1.I MS.I S2.I S1.AI MS.AI S2.AI');
        Observer.Expect('modify', 'S1.BM MS.BM S2.BM S1.M MS.M S2.M S1.AM MS.AM S2.AM');
        Observer.Expect('validate', 'S1.BV MS.BV S2.BV S1.AV MS.AV S2.AV');
        Observer.Expect('rename', 'S1.BR MS.BR S2.BR S1.R MS.R S2.R S1.AR MS.AR S2.AR');
        Observer.Expect('delete', 'S1.BD MS.BD S2.BD S1.D MS.D S2.D S1.AD MS.AD S2.AD');
        Observer.Verify();
    end;

    [Test]
    procedure TwoExtensionsPerApp_InterleavedObjectIds_K7()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K7";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S1a.BI S1b.BI S2a.BI S2b.BI S1a.I S1b.I S2a.I S2b.I S1a.AI S1b.AI S2a.AI S2b.AI');
        Observer.Expect('modify', 'S1a.BM S1b.BM S2a.BM S2b.BM S1a.M S1b.M S2a.M S2b.M S1a.AM S1b.AM S2a.AM S2b.AM');
        Observer.Expect('validate', 'S1a.BV S1b.BV S2a.BV S2b.BV S1a.AV S1b.AV S2a.AV S2b.AV');
        Observer.Expect('rename', 'S1a.BR S1b.BR S2a.BR S2b.BR S1a.R S1b.R S2a.R S2b.R S1a.AR S1b.AR S2a.AR S2b.AR');
        Observer.Expect('delete', 'S1a.BD S1b.BD S2a.BD S2b.BD S1a.D S1b.D S2a.D S2b.D S1a.AD S1b.AD S2a.AD S2b.AD');
        Observer.Verify();
    end;

    [Test]
    procedure Validate_ZxDeclaresBeforeValidateOnly_K8()
    var
        Log: Codeunit "LT TX Mx Log";
        Observer: Codeunit "Probe Observer";
        Row: Record "LT TX K8";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 1; Row.Name := 'a'; Log.Take();
        Row.Insert(true); Observer.Observe('insert', Log.Take());
        Row.Name := 'b'; Row.Modify(true); Observer.Observe('modify', Log.Take());
        Row.Validate(Name, 'c'); Observer.Observe('validate', Log.Take());
        Row.Rename(2); Observer.Observe('rename', Log.Take());
        Row.Delete(true); Observer.Observe('delete', Log.Take());
        Observer.Expect('insert', 'S2.BI S1.BI S2.I S1.I S2.AI S1.AI');
        Observer.Expect('modify', 'S2.BM S1.BM S2.M S1.M S2.AM S1.AM');
        Observer.Expect('validate', 'S2.BV ZX.BV S1.BV S2.AV S1.AV');
        Observer.Expect('rename', 'S2.BR S1.BR S2.R S1.R S2.AR S1.AR');
        Observer.Expect('delete', 'S2.BD S1.BD S2.D S1.D S2.AD S1.AD');
        Observer.Verify();
    end;
}
