// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 84900-84912 in XRecOpBufferObjects.al (log, subscribers, helper, tables
//   Row, Inner and Multi, their table extensions). Setup: Initialize() empties the three tables and the log.
// Probe (al-runner issue 10170, pull request 10173, review round 3: HIGH 1 to 7 and MED 1). Observed in a standalone app on BC 27.5,
//   28.5 and 29.0: every test gave the same values on the three versions (on 27.5 the local test run reports at most 500 tests; the
//   last 130 were observed in a second standalone app). The error text of Copy(Other, true) is the same on the three versions.
// Every site logs "site r=<Rec> x=<xRec>" in firing order, fields K/FldA/FldB/FldC (and the view, f=). Sites: T.* table trigger,
//   E.* table extension trigger (BI before Insert, I OnInsert, AI after Insert; the same for D and R), S.AR the Rename event
//   subscriber (after), P.X a table procedure on Rec that reads xRec, REC the test's record variable, DB the stored rows, AFTER
//   the Variant, RecordRef or FieldRef kept at an earlier site, read after the operation. An action is armed per site by the
//   test name: the last part of a name (VWrit, Init, Filter, ProcC, VarC, sMk, CopyO0, ...) is the action written at that site.
// Facts (the xRec of one Insert, Delete or Rename is one buffer):
//   - G1_*: a Variant, RecordRef or FieldRef taken from xRec is a copy of the buffer at that moment, written fields included
//     (VWrit, RWrit, FWrit). A later write does not reach it (VThenW, RThenW, FThenW). It keeps its values at every later site and
//     after the operation, for Insert, Delete and Rename, stored and temporary records.
//   - G2_*: every action on the xRec of the first row of DeleteAll gives what Delete(true) gives, for stored and temporary records.
//     Rows two and three of the DeleteAll get a new buffer; a view written on xRec in the first row stays for the next row (the
//     view of Rec for a stored record, the view of xRec for a temporary one).
//   - G3_*: getters (FilterGroup(), MarkedOnly(), Ascending(), GetView, GetFilter, HasFilter, Mark(), CurrentKey) change nothing.
//     Setters (SetRange, SetFilter, SetCurrentKey, Reset, FilterGroup(n), MarkedOnly(true), Ascending(false), SetView, SetRecFilter,
//     CopyFilter into xRec, CopyFilters(Other)) change the view: on a stored record the view of Rec and xRec is one view and the
//     effect stays in the caller's variable after Insert and Delete; on a temporary record only xRec changes. Rename: the view write
//     holds at the later Rename sites; a view write at an After site also reaches Rec. ChangeCompany and CopyFilter from xRec change
//     nothing. Mark(true) marks Rec too for a stored Insert and Delete, only xRec for a temporary Insert, only xRec for a stored
//     Rename (its MarkedOnly view is shared). ClearMarks shows no effect.
//   - G4_*: Get on xRec: a hit loads the row and keeps it for every later site, a miss changes nothing; an inner Insert on another
//     table in a trigger does not change the buffer.
//   - G5_*: Rename with a blank or a filtered caller view: a table procedure, a by-var codeunit or a direct write at the After sites
//     (E.AR, S.AR) shows at the later sites and reaches Rec and the caller's variable.
//   - G6_*: Init, SetRange and field writes through a table procedure on Rec or a codeunit that got xRec by var behave like the
//     direct write, at every site of Insert, Delete and Rename.
//   - G7_*: Copy into xRec: Copy(Rec) and Copy(Other), Other a temporary record with 0, 1 or 3 rows (CopyO0, CopyO1, CopyO3) or a
//     stored record (CopyS), take the whole buffer of the source's current record, view too; Count stays on the table of Rec. With
//     ShareTable = true (CopyT0, CopyT1, CopyT3 with a temporary Other) and a temporary xRec, xRec is attached to the table of
//     Other, so Count shows Other's rows. Copy(Other, true) raises "The COPY function can only be used with the shareTable
//     argument set to true if both records are temporary." (error code Argument) when xRec or the source is stored.
//   - G8_*: a table with four table extensions of one app (code in three): the table trigger's write and extension A's write
//     reach extensions C and D; the Variant read inside the trigger agrees.
// Not measured: Modify; page triggers; table extensions of several apps; Base Application tables; the xRec of a Validate (corpus
//   xrec-whole Validate tests); a RecordRef opened on the table and written through it.
// BC versions: 27, 28, 29
codeunit 84912 "REC XOpBuf Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "REC XOpBuf Log";
        Subs: Codeunit "REC XOpBuf Subs";
        Bound: Boolean;

    local procedure Initialize()
    var
        Row: Record "REC XOpBuf Row";
        Inn: Record "REC XOpBuf Inner";
        Mu: Record "REC XOpBuf Multi";
    begin
        if not Bound then
            Bound := BindSubscription(Subs);
        Row.DeleteAll(false);
        Inn.DeleteAll(false);
        Mu.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Flush(var Observer: Codeunit "Probe Observer")
    var
        i: Integer;
    begin
        Observer.Observe('lines', Format(Log.Count()));
        for i := 1 to Log.Count() do
            Observer.Observe(Format(i), Log.Line(i));
        Log.Reset();
    end;

    local procedure Stored()
    var
        P: Record "REC XOpBuf Row";
    begin
        Log.AddText('DB count=' + Format(P.Count()));
        if P.FindSet() then
            repeat
                Log.AddText('DB ' + Log.Fmt(P));
            until P.Next() = 0;
    end;

    local procedure StoredTmp(var R: Record "REC XOpBuf Row" temporary)
    var
        P: Record "REC XOpBuf Row" temporary;
    begin
        P.Copy(R, true);
        P.Reset();
        Log.AddText('DB count=' + Format(P.Count()));
        if P.FindSet() then
            repeat
                Log.AddText('DB ' + Log.Fmt(P));
            until P.Next() = 0;
    end;

    local procedure SeedRow(var R: Record "REC XOpBuf Row"; KeyV: Code[10])
    begin
        R.Init();
        R.K := KeyV;
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(false);
    end;

    local procedure Seed(var R: Record "REC XOpBuf Row")
    begin
        SeedRow(R, 'A');
    end;

    local procedure SeedOther()
    var
        S: Record "REC XOpBuf Row";
    begin
        SeedRow(S, 'S');
        S.FldA := 'SA';
        S.FldC := 'SC';
        S.Modify(false);
    end;

    [Test]
    procedure G1_InsTmp_TI_VOrig()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'VOrig');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '14');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ kept.V K=A C=NC');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'E.I kept.V K=A C=NC');
        Observer.Expect('7', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('8', 'E.AI kept.V K=A C=NC');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('11', 'P.X kept.V K=A C=NC');
        Observer.Expect('12', 'AFTER kept.V K=A C=NC');
        Observer.Expect('13', 'DB count=1');
        Observer.Expect('14', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Del_ED_VOrig()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.D', 'VOrig');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '13');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.D+ kept.V K=A C=NC');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'E.AD kept.V K=A C=NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'AFTER kept.V K=A C=NC');
        Observer.Expect('10', 'DB count=3');
        Observer.Expect('11', 'DB B|NA|1|NC');
        Observer.Expect('12', 'DB C|NA|1|NC');
        Observer.Expect('13', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Ren_ER_VOrig()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.R', 'VOrig');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '15');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.R+ r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.R+ kept.V K=A C=NC');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'E.AR kept.V K=A C=NC');
        Observer.Expect('8', 'S.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('9', 'S.AR kept.V K=A C=NC');
        Observer.Expect('10', 'REC A9|NA|1|NC');
        Observer.Expect('11', 'P.X r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('12', 'P.X kept.V K=A C=NC');
        Observer.Expect('13', 'AFTER kept.V K=A C=NC');
        Observer.Expect('14', 'DB count=1');
        Observer.Expect('15', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Ins_TI_VWrit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'VWrit');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '15');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'T.I+ kept.V K=A C=TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.I kept.V K=A C=TW');
        Observer.Expect('7', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AI kept.V K=A C=TW');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('11', 'P.X kept.V K=A C=TW');
        Observer.Expect('12', 'AFTER kept.V K=A C=TW');
        Observer.Expect('13', 'DB count=2');
        Observer.Expect('14', 'DB A|NA|1|NC');
        Observer.Expect('15', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Ins_EBI_VWrit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'VWrit');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '16');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'E.BI+ kept.V K=A C=TW');
        Observer.Expect('4', 'T.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'T.I kept.V K=A C=TW');
        Observer.Expect('6', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'E.I kept.V K=A C=TW');
        Observer.Expect('8', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'E.AI kept.V K=A C=TW');
        Observer.Expect('10', 'REC A|NA|1|NC');
        Observer.Expect('11', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('12', 'P.X kept.V K=A C=TW');
        Observer.Expect('13', 'AFTER kept.V K=A C=TW');
        Observer.Expect('14', 'DB count=2');
        Observer.Expect('15', 'DB A|NA|1|NC');
        Observer.Expect('16', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Ins_TI_VThenW()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'VThenW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '15');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'T.I+ kept.V K=A C=NC');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.I kept.V K=A C=NC');
        Observer.Expect('7', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AI kept.V K=A C=NC');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('11', 'P.X kept.V K=A C=NC');
        Observer.Expect('12', 'AFTER kept.V K=A C=NC');
        Observer.Expect('13', 'DB count=2');
        Observer.Expect('14', 'DB A|NA|1|NC');
        Observer.Expect('15', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_InsTmp_EBI_VThenW()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'VThenW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '15');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'E.BI+ kept.V K=A C=NC');
        Observer.Expect('4', 'T.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'T.I kept.V K=A C=NC');
        Observer.Expect('6', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'E.I kept.V K=A C=NC');
        Observer.Expect('8', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'E.AI kept.V K=A C=NC');
        Observer.Expect('10', 'REC A|NA|1|NC');
        Observer.Expect('11', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('12', 'P.X kept.V K=A C=NC');
        Observer.Expect('13', 'AFTER kept.V K=A C=NC');
        Observer.Expect('14', 'DB count=1');
        Observer.Expect('15', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Del_TD_RWrit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.D', 'RWrit');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '14');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'T.D+ kept.R K=A C=TW');
        Observer.Expect('5', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.D kept.R K=A C=TW');
        Observer.Expect('7', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AD kept.R K=A C=TW');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'AFTER kept.R K=A C=TW');
        Observer.Expect('11', 'DB count=3');
        Observer.Expect('12', 'DB B|NA|1|NC');
        Observer.Expect('13', 'DB C|NA|1|NC');
        Observer.Expect('14', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_InsTmp_EAI_RThenW()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AI', 'RThenW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '12');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI+ kept.R K=A C=NC');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'P.X kept.R K=A C=NC');
        Observer.Expect('10', 'AFTER kept.R K=A C=NC');
        Observer.Expect('11', 'DB count=1');
        Observer.Expect('12', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Del_ED_FOrig()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.D', 'FOrig');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '13');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.D+ kept.F C=NC');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'E.AD kept.F C=NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'AFTER kept.F C=NC');
        Observer.Expect('10', 'DB count=3');
        Observer.Expect('11', 'DB B|NA|1|NC');
        Observer.Expect('12', 'DB C|NA|1|NC');
        Observer.Expect('13', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G1_Ins_EAI_FWrit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AI', 'FWrit');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '13');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI+ kept.F C=TW');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'P.X kept.F C=TW');
        Observer.Expect('10', 'AFTER kept.F C=TW');
        Observer.Expect('11', 'DB count=2');
        Observer.Expect('12', 'DB A|NA|1|NC');
        Observer.Expect('13', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_DelTmp_single_EBD_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'C');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=2');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_all_EBD_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'C');
        R.DeleteAll(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '22');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.BD r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('7', 'E.BD+ r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('8', 'T.D r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('9', 'E.D r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('10', 'E.AD r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('11', 'E.BD r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('12', 'E.BD+ r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('13', 'T.D r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('14', 'E.D r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('15', 'E.AD r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('16', 'E.BD r=S|SA|1|SC x=S|SA|1|SC');
        Observer.Expect('17', 'E.BD+ r=S|SA|1|SC x=S|SA|1|TW');
        Observer.Expect('18', 'T.D r=S|SA|1|SC x=S|SA|1|TW');
        Observer.Expect('19', 'E.D r=S|SA|1|SC x=S|SA|1|TW');
        Observer.Expect('20', 'E.AD r=S|SA|1|SC x=S|SA|1|TW');
        Observer.Expect('21', 'REC A|NA|1|NC');
        Observer.Expect('22', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure G2_DelTmp_all_EBD_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'C');
        R.DeleteAll(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '17');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.BD r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('7', 'E.BD+ r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('8', 'T.D r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('9', 'E.D r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('10', 'E.AD r=B|NA|1|NC x=B|NA|1|TW');
        Observer.Expect('11', 'E.BD r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('12', 'E.BD+ r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('13', 'T.D r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('14', 'E.D r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('15', 'E.AD r=C|NA|1|NC x=C|NA|1|TW');
        Observer.Expect('16', 'REC A|NA|1|NC');
        Observer.Expect('17', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure G2_DelTmp_single_TD_Init()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.D', 'Init');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D+ r=A|NA|1|NC x=A||0|');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=2');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_single_EBD_Init()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'Init');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A||0|');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A||0|');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_DelTmp_single_EBD_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'Filter');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=2');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_single_ED_FilterC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.D', 'FilterC');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_single_EAD_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AD', 'ProcC');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AD+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_all_EAD_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AD', 'ProcC');
        R.DeleteAll(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '22');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AD+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.BD r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('7', 'T.D r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('8', 'E.D r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('9', 'E.AD r=B|NA|1|NC x=B|NA|1|NC');
        Observer.Expect('10', 'E.AD+ r=B|NA|1|NC x=B|NA|1|PMUT');
        Observer.Expect('11', 'E.BD r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('12', 'T.D r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('13', 'E.D r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('14', 'E.AD r=C|NA|1|NC x=C|NA|1|NC');
        Observer.Expect('15', 'E.AD+ r=C|NA|1|NC x=C|NA|1|PMUT');
        Observer.Expect('16', 'E.BD r=S|SA|1|SC x=S|SA|1|SC');
        Observer.Expect('17', 'T.D r=S|SA|1|SC x=S|SA|1|SC');
        Observer.Expect('18', 'E.D r=S|SA|1|SC x=S|SA|1|SC');
        Observer.Expect('19', 'E.AD r=S|SA|1|SC x=S|SA|1|SC');
        Observer.Expect('20', 'E.AD+ r=S|SA|1|SC x=S|SA|1|PMUT');
        Observer.Expect('21', 'REC A|NA|1|NC');
        Observer.Expect('22', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_all_TD_ProcFilter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.D', 'ProcFilter');
        R.DeleteAll(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '22');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('4', 'E.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('6', 'E.BD r=B|NA|1|NC f=FldA: FA x=B|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'T.D r=B|NA|1|NC f=FldA: FA x=B|NA|1|NC f=FldA: FA');
        Observer.Expect('8', 'T.D+ r=B|NA|1|NC f=FldA: FA x=B|NA|1|PC f=FldA: FA');
        Observer.Expect('9', 'E.D r=B|NA|1|NC f=FldA: FA x=B|NA|1|PC f=FldA: FA');
        Observer.Expect('10', 'E.AD r=B|NA|1|NC f=FldA: FA x=B|NA|1|PC f=FldA: FA');
        Observer.Expect('11', 'E.BD r=C|NA|1|NC f=FldA: FA x=C|NA|1|NC f=FldA: FA');
        Observer.Expect('12', 'T.D r=C|NA|1|NC f=FldA: FA x=C|NA|1|NC f=FldA: FA');
        Observer.Expect('13', 'T.D+ r=C|NA|1|NC f=FldA: FA x=C|NA|1|PC f=FldA: FA');
        Observer.Expect('14', 'E.D r=C|NA|1|NC f=FldA: FA x=C|NA|1|PC f=FldA: FA');
        Observer.Expect('15', 'E.AD r=C|NA|1|NC f=FldA: FA x=C|NA|1|PC f=FldA: FA');
        Observer.Expect('16', 'E.BD r=S|SA|1|SC f=FldA: FA x=S|SA|1|SC f=FldA: FA');
        Observer.Expect('17', 'T.D r=S|SA|1|SC f=FldA: FA x=S|SA|1|SC f=FldA: FA');
        Observer.Expect('18', 'T.D+ r=S|SA|1|SC f=FldA: FA x=S|SA|1|PC f=FldA: FA');
        Observer.Expect('19', 'E.D r=S|SA|1|SC f=FldA: FA x=S|SA|1|PC f=FldA: FA');
        Observer.Expect('20', 'E.AD r=S|SA|1|SC f=FldA: FA x=S|SA|1|PC f=FldA: FA');
        Observer.Expect('21', 'REC A|NA|1|NC');
        Observer.Expect('22', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure G2_Del_allf_EAD_VarC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        R.SetRange(K, 'A', 'B');
        Log.Reset();
        Log.SetAct('E.AD', 'VarC');
        R.DeleteAll(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '14');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC f=K: A..B x=A|NA|1|NC f=K: A..B');
        Observer.Expect('2', 'T.D r=A|NA|1|NC f=K: A..B x=A|NA|1|NC f=K: A..B');
        Observer.Expect('3', 'E.D r=A|NA|1|NC f=K: A..B x=A|NA|1|NC f=K: A..B');
        Observer.Expect('4', 'E.AD r=A|NA|1|NC f=K: A..B x=A|NA|1|NC f=K: A..B');
        Observer.Expect('5', 'E.AD+ r=A|NA|1|NC f=K: A..B x=A|NA|1|HW f=K: A..B');
        Observer.Expect('6', 'E.BD r=B|NA|1|NC f=K: A..B x=B|NA|1|NC f=K: A..B');
        Observer.Expect('7', 'T.D r=B|NA|1|NC f=K: A..B x=B|NA|1|NC f=K: A..B');
        Observer.Expect('8', 'E.D r=B|NA|1|NC f=K: A..B x=B|NA|1|NC f=K: A..B');
        Observer.Expect('9', 'E.AD r=B|NA|1|NC f=K: A..B x=B|NA|1|NC f=K: A..B');
        Observer.Expect('10', 'E.AD+ r=B|NA|1|NC f=K: A..B x=B|NA|1|HW f=K: A..B');
        Observer.Expect('11', 'REC A|NA|1|NC f=K: A..B');
        Observer.Expect('12', 'DB count=2');
        Observer.Expect('13', 'DB C|NA|1|NC');
        Observer.Expect('14', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ins_EBI_gFG()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'gFG');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'g FilterGroup=0');
        Observer.Expect('3', 'E.BI+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'DB count=2');
        Observer.Expect('10', 'DB A|NA|1|NC');
        Observer.Expect('11', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ins_EI_gAsc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.I', 'gAsc');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'g Ascending=Yes');
        Observer.Expect('5', 'E.I+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'DB count=2');
        Observer.Expect('10', 'DB A|NA|1|NC');
        Observer.Expect('11', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Del_EBD_gAsc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'gAsc');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'g Ascending=Yes');
        Observer.Expect('3', 'E.BD+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'DB count=3');
        Observer.Expect('9', 'DB B|NA|1|NC');
        Observer.Expect('10', 'DB C|NA|1|NC');
        Observer.Expect('11', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ins_EBI_sFG()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'sFG');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC fg=2 x=A|NA|1|NC fg=2');
        Observer.Expect('3', 'T.I r=A|NA|1|NC fg=2 x=A|NA|1|NC fg=2');
        Observer.Expect('4', 'E.I r=A|NA|1|NC fg=2 x=A|NA|1|NC fg=2');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC fg=2 x=A|NA|1|NC fg=2');
        Observer.Expect('6', 'REC A|NA|1|NC fg=2');
        Observer.Expect('7', 'P.X r=A|NA|1|NC fg=2 x=||0| fg=2');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ins_EI_sMk()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.I', 'sMk');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Del_EBD_sMk()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'sMk');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ren_EAR_sClM()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AR', 'sClM');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Del_EBD_sCFi()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'sCFi');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ins_EBI_sCFo()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'sCFo');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC f=FldA: OA x=A|NA|1|NC f=FldA: OA');
        Observer.Expect('3', 'T.I r=A|NA|1|NC f=FldA: OA x=A|NA|1|NC f=FldA: OA');
        Observer.Expect('4', 'E.I r=A|NA|1|NC f=FldA: OA x=A|NA|1|NC f=FldA: OA');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC f=FldA: OA x=A|NA|1|NC f=FldA: OA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: OA');
        Observer.Expect('7', 'P.X r=A|NA|1|NC f=FldA: OA x=||0| f=FldA: OA');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_InsTmp_EBI_sChC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'sChC');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G3_Ren_EBR_sChC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BR', 'sChC');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR+ r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Del_GetHitW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'GetHitW');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Ren_GetHitW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BR', 'GetHitW');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR+ r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'E.R r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_InsTmp_TI_GetMissW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'GetMissW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Ins_TI_GetHit_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'GetHit');
        Log.SetAct('T.I', 'C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=S|SA|1|TW');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'DB count=2');
        Observer.Expect('10', 'DB A|NA|1|NC');
        Observer.Expect('11', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_InsTmp_GetMiss_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'GetMiss');
        Log.SetAct('E.I', 'C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'REC A|NA|1|NC');
        Observer.Expect('8', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Ins_TI_InnerW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'InnerW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '13');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'IN xRec.Get(X)=No');
        Observer.Expect('3', 'IN xRec.Get(I)=No');
        Observer.Expect('4', 'IN xRec.FldC=');
        Observer.Expect('5', 'E.BI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'T.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('11', 'DB count=2');
        Observer.Expect('12', 'DB A|NA|1|NC');
        Observer.Expect('13', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_InsTmp_TI_InnerW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'InnerW');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '12');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'IN xRec.Get(X)=No');
        Observer.Expect('3', 'IN xRec.Get(I)=No');
        Observer.Expect('4', 'IN xRec.FldC=');
        Observer.Expect('5', 'E.BI+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'T.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('11', 'DB count=1');
        Observer.Expect('12', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Del_InnerW_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'InnerW');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '13');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'IN xRec.Get(X)=No');
        Observer.Expect('3', 'IN xRec.Get(I)=No');
        Observer.Expect('4', 'IN xRec.FldC=');
        Observer.Expect('5', 'E.BD+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'T.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'REC A|NA|1|NC');
        Observer.Expect('10', 'DB count=3');
        Observer.Expect('11', 'DB B|NA|1|NC');
        Observer.Expect('12', 'DB C|NA|1|NC');
        Observer.Expect('13', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Ins_GetHit_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'GetHit');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Del_GetHit_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'GetHit');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=S|SA|1|SC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Ins_GetMiss_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'GetMiss');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G4_Del_GetMiss_none()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'GetMiss');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_EAR_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AR', 'C');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_EAR_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AR', 'ProcC');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_EAR_ProcInit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AR', 'ProcInit');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC x=A||0|');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A||0|');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A||0|');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_EAR_VarC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AR', 'VarC');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC x=A|NA|1|HW');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A|NA|1|HW');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|HW');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_SAR_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('S.AR', 'C');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'S.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'S.AR+ r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_blank_SAR_ProcInit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('S.AR', 'ProcInit');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'S.AR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('6', 'S.AR+ r=A9|NA|1|NC x=A||0|');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A||0|');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_f_EAR_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        R.SetFilter(FldA, '<>ZZ');
        Log.Reset();
        Log.SetAct('E.AR', 'C');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('4', 'E.AR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('5', 'E.AR+ r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('7', 'REC A9|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G5_Ren_f_ER_EAR_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        R.SetFilter(FldA, '<>ZZ');
        Log.Reset();
        Log.SetAct('E.R', 'ProcC');
        Log.SetAct('E.AR', 'ProcC');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('4', 'E.R+ r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|PMUT f=FldA: <>ZZ');
        Observer.Expect('5', 'E.AR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|PMUT f=FldA: <>ZZ');
        Observer.Expect('6', 'E.AR+ r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|PMUT f=FldA: <>ZZ');
        Observer.Expect('7', 'S.AR r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|PMUT f=FldA: <>ZZ');
        Observer.Expect('8', 'REC A9|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC f=FldA: <>ZZ x=A|NA|1|PMUT f=FldA: <>ZZ');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_TI_Init()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'Init');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A||0|');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Del_ED_Init()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.D', 'Init');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.D+ r=A|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=A||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ren_EBR_Init()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BR', 'Init');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR+ r=A9|NA|1|NC x=A||0|');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A||0|');
        Observer.Expect('4', 'E.R r=A9|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AR r=A9|NA|1|NC x=A||0|');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=A||0|');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=A||0|');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_EI_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.I', 'Filter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Del_EBD_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'Filter');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('3', 'T.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('4', 'E.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC f=FldA: FA x=A|NA|1|NC f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_TI_ProcInit()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'ProcInit');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A||0|');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A||0|');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_InsTmp_EBI_ProcFilter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'ProcFilter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| f=FldA: FA');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Del_EBD_ProcFilter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'ProcFilter');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('3', 'T.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('4', 'E.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC f=FldA: FA x=A|NA|1|PC f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_EBI_VarFilter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BI', 'VarFilter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|HW f=FldA: FA');
        Observer.Expect('3', 'T.I r=A|NA|1|NC f=FldA: FA x=A|NA|1|HW f=FldA: FA');
        Observer.Expect('4', 'E.I r=A|NA|1|NC f=FldA: FA x=A|NA|1|HW f=FldA: FA');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC f=FldA: FA x=A|NA|1|HW f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_EAI_VarFilter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AI', 'VarFilter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|HW f=FldA: FA');
        Observer.Expect('6', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('7', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_InsTmp_TI_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('T.I', 'ProcC');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G6_Ins_EAI_ProcC()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.AI', 'ProcC');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.AI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.AI+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_InsTmp_TI_CopyRec()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyRec');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('3', 'T.I+ r=A|NA|99|NC x=A|NA|99|NC xn=0 xtmp=Yes');
        Observer.Expect('4', 'E.I r=A|NA|99|NC x=A|NA|99|NC xn=0 xtmp=Yes');
        Observer.Expect('5', 'E.AI r=A|NA|99|NC x=A|NA|99|NC xn=1 xtmp=Yes');
        Observer.Expect('6', 'REC A|NA|99|NC');
        Observer.Expect('7', 'P.X r=A|NA|99|NC x=||0| xn=1 xtmp=Yes');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|99|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_TI_CopyO0()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyO0');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=||0| xn=1 xtmp=No');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=||0| xn=1 xtmp=No');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=||0| xn=2 xtmp=No');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=2 xtmp=No');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Del_EBD_CopyO0()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'CopyO0');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BD+ r=A|NA|1|NC x=||0|');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=||0|');
        Observer.Expect('4', 'E.D r=A|NA|1|NC x=||0|');
        Observer.Expect('5', 'E.AD r=A|NA|1|NC x=||0|');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'DB count=3');
        Observer.Expect('8', 'DB B|NA|1|NC');
        Observer.Expect('9', 'DB C|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_TI_CopyO1()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyO1');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=O1|OA|101|OC1 xn=2 xtmp=No');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=2 xtmp=No');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_InsTmp_EBI_CopyO1()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.BI', 'CopyO1');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=O1|OA|101|OC1 xn=0 xtmp=Yes');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=O1|OA|101|OC1 xn=0 xtmp=Yes');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=O1|OA|101|OC1 xn=0 xtmp=Yes');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=Yes');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=1 xtmp=Yes');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ren_ER_CopyO1()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.R', 'CopyO1');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('2', 'T.R r=A9|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('3', 'E.R r=A9|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('4', 'E.R+ r=A9|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('5', 'E.AR r=A9|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('6', 'S.AR r=A9|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('7', 'REC A9|NA|1|NC');
        Observer.Expect('8', 'P.X r=A9|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=No');
        Observer.Expect('9', 'DB count=1');
        Observer.Expect('10', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_InsTmp_EI_CopyO3()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.I', 'CopyO3');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('4', 'E.I+ r=A|NA|1|NC x=O1|OA|101|OC1 xn=0 xtmp=Yes');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=Yes');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=1 xtmp=Yes');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_TI_CopyT0()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyT0');
        asserterror R.Insert(true);
        Observer.ObserveError('copy');
        Observer.Expect('copy|text', 'The COPY function can only be used with the shareTable argument set to true if both records are temporary.');
        Observer.Expect('copy|code', 'Argument');
        Observer.Verify();
    end;

    [Test]
    procedure G7_InsTmp_EI_CopyT0()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.I', 'CopyT0');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('3', 'E.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('4', 'E.I+ r=A|NA|1|NC x=||0| xn=0 xtmp=Yes');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=||0| xn=0 xtmp=Yes');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=0 xtmp=Yes');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_InsTmp_TI_CopyT1()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyT1');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('2', 'T.I r=A|NA|1|NC x=A|NA|1|NC xn=0 xtmp=Yes');
        Observer.Expect('3', 'T.I+ r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=Yes');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=Yes');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=O1|OA|101|OC1 xn=1 xtmp=Yes');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=1 xtmp=Yes');
        Observer.Expect('8', 'DB count=1');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_EBI_CopyT1()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.BI', 'CopyT1');
        asserterror R.Insert(true);
        Observer.ObserveError('copy');
        Observer.Expect('copy|text', 'The COPY function can only be used with the shareTable argument set to true if both records are temporary.');
        Observer.Expect('copy|code', 'Argument');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_EBI_CopyS()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('E.BI', 'CopyS');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Log.ReadKept('AFTER');
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'E.BI r=A|NA|1|NC x=A|NA|1|NC xn=1 xtmp=No');
        Observer.Expect('2', 'E.BI+ r=A|NA|1|NC x=||0| xn=1 xtmp=No');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=||0| xn=1 xtmp=No');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=||0| xn=1 xtmp=No');
        Observer.Expect('5', 'E.AI r=A|NA|1|NC x=||0| xn=2 xtmp=No');
        Observer.Expect('6', 'REC A|NA|1|NC');
        Observer.Expect('7', 'P.X r=A|NA|1|NC x=||0| xn=2 xtmp=No');
        Observer.Expect('8', 'DB count=2');
        Observer.Expect('9', 'DB A|NA|1|NC');
        Observer.Expect('10', 'DB S|SA|1|SC');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Ins_TI_CopyST()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetCountOn();
        Log.SetAct('T.I', 'CopyST');
        asserterror R.Insert(true);
        Observer.ObserveError('copy');
        Observer.Expect('copy|text', 'The COPY function can only be used with the shareTable argument set to true if both records are temporary.');
        Observer.Expect('copy|code', 'Argument');
        Observer.Verify();
    end;

    [Test]
    procedure G7_Del_EBD_CopyST()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "REC XOpBuf Row";
    begin
        Initialize();
        SeedOther();
        Seed(R);
        SeedRow(R, 'B');
        SeedRow(R, 'C');
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetAct('E.BD', 'CopyST');
        asserterror R.Delete(true);
        Observer.ObserveError('copy');
        Observer.Expect('copy|text', 'The COPY function can only be used with the shareTable argument set to true if both records are temporary.');
        Observer.Expect('copy|code', 'Argument');
        Observer.Verify();
    end;

    [Test]
    procedure G8_Multi_none()
    var
        Observer: Codeunit "Probe Observer";
        M: Record "REC XOpBuf Multi";
    begin
        Initialize();
        M.Init();
        M.K := 'A';
        M.FldC := 'NC';
        Log.Reset();
        Log.SetAct2('none');
        M.Insert(true);
        M.Get('A');
        Log.AddText('DB ' + M.K + '|' + M.FldC);
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'M.C.BI x=A|NC');
        Observer.Expect('2', 'M.T.I x=A|NC');
        Observer.Expect('3', 'M.A.I x=A|NC');
        Observer.Expect('4', 'M.A.I var=A|NC');
        Observer.Expect('5', 'M.C.I x=A|NC');
        Observer.Expect('6', 'M.C.I var=A|NC');
        Observer.Expect('7', 'M.D.AI x=A|NC');
        Observer.Expect('8', 'M.D.AI var=A|NC');
        Observer.Expect('9', 'DB A|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G8_Multi_TableWrites()
    var
        Observer: Codeunit "Probe Observer";
        M: Record "REC XOpBuf Multi";
    begin
        Initialize();
        M.Init();
        M.K := 'A';
        M.FldC := 'NC';
        Log.Reset();
        Log.SetAct2('TableWrites');
        M.Insert(true);
        M.Get('A');
        Log.AddText('DB ' + M.K + '|' + M.FldC);
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'M.C.BI x=A|NC');
        Observer.Expect('2', 'M.T.I x=A|NC');
        Observer.Expect('3', 'M.T.I+ x=A|TW');
        Observer.Expect('4', 'M.A.I x=A|TW');
        Observer.Expect('5', 'M.A.I var=A|TW');
        Observer.Expect('6', 'M.C.I x=A|TW');
        Observer.Expect('7', 'M.C.I var=A|TW');
        Observer.Expect('8', 'M.D.AI x=A|TW');
        Observer.Expect('9', 'M.D.AI var=A|TW');
        Observer.Expect('10', 'DB A|NC');
        Observer.Verify();
    end;

    [Test]
    procedure G8_Multi_ExtAWrites()
    var
        Observer: Codeunit "Probe Observer";
        M: Record "REC XOpBuf Multi";
    begin
        Initialize();
        M.Init();
        M.K := 'A';
        M.FldC := 'NC';
        Log.Reset();
        Log.SetAct2('ExtAWrites');
        M.Insert(true);
        M.Get('A');
        Log.AddText('DB ' + M.K + '|' + M.FldC);
        Flush(Observer);
        Observer.Expect('lines', '10');
        Observer.Expect('1', 'M.C.BI x=A|NC');
        Observer.Expect('2', 'M.T.I x=A|NC');
        Observer.Expect('3', 'M.A.I x=A|NC');
        Observer.Expect('4', 'M.A.I+ x=A|XA');
        Observer.Expect('5', 'M.A.I var=A|XA');
        Observer.Expect('6', 'M.C.I x=A|XA');
        Observer.Expect('7', 'M.C.I var=A|XA');
        Observer.Expect('8', 'M.D.AI x=A|XA');
        Observer.Expect('9', 'M.D.AI var=A|XA');
        Observer.Expect('10', 'DB A|NC');
        Observer.Verify();
    end;
}
