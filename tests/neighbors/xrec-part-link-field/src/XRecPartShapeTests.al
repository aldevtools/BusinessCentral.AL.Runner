// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160); objects of XRecPartShapeObjects.al and "TBL QXP Head" (XRecPartProcObjects.al).
// Probe (al-runner issue 6924): the xRec that the triggers of a list part row and of an own page read, for further shapes of a new line.
// Area (one test per cell; a hosted cell runs once with the part in a Card page and once in a Document page):
//   Split  - a new line on a part with AutoSplitKey, also with another key order, another view and SaveRecord.
//   Miss   - GoToKey on the part that finds nothing, before and after New().
//   Try    - writes through the page inside a TryFunction that returns true or fails.
//   Upd    - CurrPage.Update(false/true) from a field's OnValidate on a row that is not the first, and the row the part stands on afterwards.
//   Prov   - a new line of a part that gets its link from another part.
//   Second - a new line after the host page moved to another row.
//   Temp   - pages on a temporary record.
// Measured on BC 28.5 (local container):
//   Card and Document hosts log the same in every hosted cell.
//   In an insert trigger the page, the table and the table extension read the same xRec; the same holds for the modify triggers.
//   Miss, New() then a GoToKey that finds nothing: the part stands on the existing first line again, not on the blank line.
//   Miss, GoToKey of a host row that does not exist returns false; a later insert never gets a row of another host row as xRec.
//   Try: the line is written and kept, also when the TryFunction fails.
//   Upd: with Update(false) the typed Qty is not stored, with Update(true) it is; the part stays on the edited line.
//   Prov: the xRec of a new sub line is the first sub row of the first provider line, also when the provider stands on a line without sub rows.
// BC versions: 27, 28, 29

codeunit 79735 "TBL QXS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        QxsLog: Codeunit "TBL QXS Log";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure Split_DescLast_Card()
    var
        Host: TestPage "TBL QXS Desc Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.SeqF.SetValue(5);
        QxsLog.Step('seq');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|30000|10|C|3');
        Observer.Expect('l5', 'VS r=H1|50000|5|a|0 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#seq');
        Observer.Expect('l7', 'VQ r=H1|50000|5|a|3 x=H1|50000|5|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|50000|5|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|5|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_Rows25Last_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H3');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H3');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H3|0|0|a|0 x=H3|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H3|260000|0|a|0 x=H3|250000|25||25');
        Observer.Expect('l5', 'VQ r=H3|260000|0|a|3 x=H3|260000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H3|260000|0|a|3 x=H3|260000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H3|200000|20||20 H3|210000|21||21 H3|220000|22||22 H3|230000|23||23 H3|240000|24||24 H3|250000|25||25 H3|260000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_NoMove_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H2|0|0|a|0 x=H2|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H2|20000|0|a|0 x=H2|10000|0|E|7');
        Observer.Expect('l5', 'VQ r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|20000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_FirstNewSecond_Card()
    var
        Host: TestPage "TBL QXS Seq Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H2|0|0|a|0 x=H2|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H2|20000|0|a|0 x=H2|10000|0|E|7');
        Observer.Expect('l5', 'VQ r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|20000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_OwnView_Card()
    var
        Host: TestPage "TBL QXS OwnView Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VQ r=H1|50000|0|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H1|50000|0|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_KeyFirst_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(45000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|45000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H1|45000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VD r=H1|45000|0|a|0 x=H1|45000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|45000|0|a|3 x=H1|45000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|45000|0|a|3 x=H1|45000|0||0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|45000|0|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_SaveRecord_Card()
    var
        Host: TestPage "TBL QXS Save Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.SaveF.SetValue(3);
        QxsLog.Step('save');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'VQ r=H1|0|0|a|3 x=H1|0|0|a|0');
        Observer.Expect('l5', 'IR,TI,EI r=H1|50000|0|a|3 x=H1|0|0|a|0');
        Observer.Expect('l6', '#save');
        Observer.Expect('l7', 'VD r=H1|50000|0|b|3 x=H1|50000|0|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'MR,TM,EM r=H1|50000|0|b|3 x=H1|50000|0|a|3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_DescLast_Doc()
    var
        Host: TestPage "TBL QXS Desc Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.SeqF.SetValue(5);
        QxsLog.Step('seq');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|30000|10|C|3');
        Observer.Expect('l5', 'VS r=H1|50000|5|a|0 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#seq');
        Observer.Expect('l7', 'VQ r=H1|50000|5|a|3 x=H1|50000|5|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|50000|5|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|5|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_Rows25Last_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H3');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H3');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H3|0|0|a|0 x=H3|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H3|260000|0|a|0 x=H3|250000|25||25');
        Observer.Expect('l5', 'VQ r=H3|260000|0|a|3 x=H3|260000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H3|260000|0|a|3 x=H3|260000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H3|200000|20||20 H3|210000|21||21 H3|220000|22||22 H3|230000|23||23 H3|240000|24||24 H3|250000|25||25 H3|260000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_NoMove_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H2|0|0|a|0 x=H2|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H2|20000|0|a|0 x=H2|10000|0|E|7');
        Observer.Expect('l5', 'VQ r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|20000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_FirstNewSecond_Doc()
    var
        Host: TestPage "TBL QXS Seq Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H2|0|0|a|0 x=H2|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H2|20000|0|a|0 x=H2|10000|0|E|7');
        Observer.Expect('l5', 'VQ r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H2|20000|0|a|3 x=H2|20000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|20000|0|a|3');
        Observer.Verify();
    end;

    [Test]
    procedure Split_OwnView_Doc()
    var
        Host: TestPage "TBL QXS OwnView Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VQ r=H1|50000|0|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'MR,TM,EM r=H1|50000|0|a|3 x=H1|50000|0|a|0');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_KeyFirst_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(45000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|45000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H1|45000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VD r=H1|45000|0|a|0 x=H1|45000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|45000|0|a|3 x=H1|45000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|45000|0|a|3 x=H1|45000|0||0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|45000|0|a|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Split_SaveRecord_Doc()
    var
        Host: TestPage "TBL QXS Save Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.SaveF.SetValue(3);
        QxsLog.Step('save');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'VQ r=H1|0|0|a|3 x=H1|0|0|a|0');
        Observer.Expect('l5', 'IR,TI,EI r=H1|50000|0|a|3 x=H1|0|0|a|0');
        Observer.Expect('l6', '#save');
        Observer.Expect('l7', 'VD r=H1|50000|0|b|3 x=H1|50000|0|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'MR,TM,EM r=H1|50000|0|b|3 x=H1|50000|0|a|3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|3 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_OnRow_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', 'VQ r=H1|10000|20|A|5 x=H1|10000|20|A|1');
        Observer.Expect('l3', '#qty');
        Observer.Expect('l4', 'MR,TM,EM r=H1|10000|20|A|5 x=H1|10000|20|A|1');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l7', '#line');
        Observer.Expect('l8', 'IR,TI,EI r=H1|50000|0||0 x=H1|10000|20|A|5');
        Observer.Expect('l9', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l10', '#descr');
        Observer.Expect('l11', 'MR,TM,EM r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|5 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|0 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_NewThenMiss_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#miss');
        Observer.Expect('l3', 'VL r=H1|10000|20|A|1 x=H1|10000|20|A|1');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'VD r=H1|10000|20|a|1 x=H1|10000|20|A|1');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|10000|20|a|5 x=H1|10000|20|a|1');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|10000|20|a|5 x=H1|10000|20|A|1');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|a|5 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_MissThenNew_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'IR,TI,EI r=H1|50000|0||0 x=H1|10000|20|A|1');
        Observer.Expect('l6', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l7', '#descr');
        Observer.Expect('l8', 'VQ r=H1|50000|0|a|5 x=H1|50000|0|a|0');
        Observer.Expect('l9', '#qty');
        Observer.Expect('l10', 'MR,TM,EM r=H1|50000|0|a|5 x=H1|50000|0||0');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_OnRow_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', 'VQ r=H2|10000|0|E|5 x=H2|10000|0|E|7');
        Observer.Expect('l3', '#qty');
        Observer.Expect('l4', 'MR,TM,EM r=H2|10000|0|E|5 x=H2|10000|0|E|7');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', 'VL r=H2|50000|0||0 x=H2|0|0||0');
        Observer.Expect('l7', '#line');
        Observer.Expect('l8', 'IR,TI,EI r=H2|50000|0||0 x=H2|10000|0|E|5');
        Observer.Expect('l9', 'VD r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l10', '#descr');
        Observer.Expect('l11', 'MR,TM,EM r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|5 H2|50000|0|a|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_NewThenMiss_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#miss');
        Observer.Expect('l3', 'VL r=H2|10000|0|E|7 x=H2|10000|0|E|7');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'VD r=H2|10000|0|a|7 x=H2|10000|0|E|7');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H2|10000|0|a|5 x=H2|10000|0|a|7');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H2|10000|0|a|5 x=H2|10000|0|E|7');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H2|10000|0|a|5');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_MissThenNew_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'VL r=H2|50000|0||0 x=H2|0|0||0');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'IR,TI,EI r=H2|50000|0||0 x=H2|10000|0|E|7');
        Observer.Expect('l6', 'VD r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l7', '#descr');
        Observer.Expect('l8', 'VQ r=H2|50000|0|a|5 x=H2|50000|0|a|0');
        Observer.Expect('l9', '#qty');
        Observer.Expect('l10', 'MR,TM,EM r=H2|50000|0|a|5 x=H2|50000|0||0');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|50000|0|a|5');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_OnRow_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', 'VQ r=H1|10000|20|A|5 x=H1|10000|20|A|1');
        Observer.Expect('l3', '#qty');
        Observer.Expect('l4', 'MR,TM,EM r=H1|10000|20|A|5 x=H1|10000|20|A|1');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l7', '#line');
        Observer.Expect('l8', 'IR,TI,EI r=H1|50000|0||0 x=H1|10000|20|A|5');
        Observer.Expect('l9', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l10', '#descr');
        Observer.Expect('l11', 'MR,TM,EM r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|5 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|0 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_NewThenMiss_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#miss');
        Observer.Expect('l3', 'VL r=H1|10000|20|A|1 x=H1|10000|20|A|1');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'VD r=H1|10000|20|a|1 x=H1|10000|20|A|1');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|10000|20|a|5 x=H1|10000|20|a|1');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H1|10000|20|a|5 x=H1|10000|20|A|1');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|a|5 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_FirstHost_MissThenNew_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'IR,TI,EI r=H1|50000|0||0 x=H1|10000|20|A|1');
        Observer.Expect('l6', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l7', '#descr');
        Observer.Expect('l8', 'VQ r=H1|50000|0|a|5 x=H1|50000|0|a|0');
        Observer.Expect('l9', '#qty');
        Observer.Expect('l10', 'MR,TM,EM r=H1|50000|0|a|5 x=H1|50000|0||0');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|a|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_OnRow_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', 'VQ r=H2|10000|0|E|5 x=H2|10000|0|E|7');
        Observer.Expect('l3', '#qty');
        Observer.Expect('l4', 'MR,TM,EM r=H2|10000|0|E|5 x=H2|10000|0|E|7');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', 'VL r=H2|50000|0||0 x=H2|0|0||0');
        Observer.Expect('l7', '#line');
        Observer.Expect('l8', 'IR,TI,EI r=H2|50000|0||0 x=H2|10000|0|E|5');
        Observer.Expect('l9', 'VD r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l10', '#descr');
        Observer.Expect('l11', 'MR,TM,EM r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|5 H2|50000|0|a|0');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_NewThenMiss_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#miss');
        Observer.Expect('l3', 'VL r=H2|10000|0|E|7 x=H2|10000|0|E|7');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'VD r=H2|10000|0|a|7 x=H2|10000|0|E|7');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H2|10000|0|a|5 x=H2|10000|0|a|7');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'MR,TM,EM r=H2|10000|0|a|5 x=H2|10000|0|E|7');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H2|10000|0|a|5');
        Observer.Verify();
    end;

    [Test]
    procedure Miss_LaterHost_MissThenNew_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.First();
        QxsLog.Reset();
        if not Host.GoToKey('H9') then QxsLog.Step('miss');
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(5);
        QxsLog.Step('qty');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H2');
        Observer.Expect('l1', '#miss');
        Observer.Expect('l2', '#new');
        Observer.Expect('l3', 'VL r=H2|50000|0||0 x=H2|0|0||0');
        Observer.Expect('l4', '#line');
        Observer.Expect('l5', 'IR,TI,EI r=H2|50000|0||0 x=H2|10000|0|E|7');
        Observer.Expect('l6', 'VD r=H2|50000|0|a|0 x=H2|50000|0||0');
        Observer.Expect('l7', '#descr');
        Observer.Expect('l8', 'VQ r=H2|50000|0|a|5 x=H2|50000|0|a|0');
        Observer.Expect('l9', '#qty');
        Observer.Expect('l10', 'MR,TM,EM r=H2|50000|0|a|5 x=H2|50000|0||0');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H2|10000|0|E|7 H2|50000|0|a|5');
        Observer.Verify();
    end;

    [Test]
    procedure Try_True_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if TryTypeCard(Host) then QxsLog.Step('returned true') else QxsLog.Step('returned false ' + GetLastErrorText());
        Host.Lines.DescrF.SetValue('after');
        QxsLog.Step('after');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l4', 'VD r=H1|50000|0|t|0 x=H1|50000|0||0');
        Observer.Expect('l5', 'VQ r=H1|50000|0|t|5 x=H1|50000|0|t|0');
        Observer.Expect('l6', 'MR,TM,EM r=H1|50000|0|t|5 x=H1|50000|0||0');
        Observer.Expect('l7', '#returned true');
        Observer.Expect('l8', 'VD r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l9', '#after');
        Observer.Expect('l10', 'MR,TM,EM r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|after|4 H1|50000|0|t|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Try_Fails_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if TryTypeFailCard(Host) then QxsLog.Step('returned true') else QxsLog.Step('returned false ' + GetLastErrorText());
        Host.Lines.DescrF.SetValue('after');
        QxsLog.Step('after');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l4', 'VD r=H1|50000|0|t|0 x=H1|50000|0||0');
        Observer.Expect('l5', 'VQ r=H1|50000|0|t|5 x=H1|50000|0|t|0');
        Observer.Expect('l6', 'MR,TM,EM r=H1|50000|0|t|5 x=H1|50000|0||0');
        Observer.Expect('l7', '#returned false boom');
        Observer.Expect('l8', 'VD r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l9', '#after');
        Observer.Expect('l10', 'MR,TM,EM r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|after|4 H1|50000|0|t|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Try_True_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if TryTypeDoc(Host) then QxsLog.Step('returned true') else QxsLog.Step('returned false ' + GetLastErrorText());
        Host.Lines.DescrF.SetValue('after');
        QxsLog.Step('after');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l4', 'VD r=H1|50000|0|t|0 x=H1|50000|0||0');
        Observer.Expect('l5', 'VQ r=H1|50000|0|t|5 x=H1|50000|0|t|0');
        Observer.Expect('l6', 'MR,TM,EM r=H1|50000|0|t|5 x=H1|50000|0||0');
        Observer.Expect('l7', '#returned true');
        Observer.Expect('l8', 'VD r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l9', '#after');
        Observer.Expect('l10', 'MR,TM,EM r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|after|4 H1|50000|0|t|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Try_Fails_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        if TryTypeFailDoc(Host) then QxsLog.Step('returned true') else QxsLog.Step('returned false ' + GetLastErrorText());
        Host.Lines.DescrF.SetValue('after');
        QxsLog.Step('after');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l4', 'VD r=H1|50000|0|t|0 x=H1|50000|0||0');
        Observer.Expect('l5', 'VQ r=H1|50000|0|t|5 x=H1|50000|0|t|0');
        Observer.Expect('l6', 'MR,TM,EM r=H1|50000|0|t|5 x=H1|50000|0||0');
        Observer.Expect('l7', '#returned false boom');
        Observer.Expect('l8', 'VD r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l9', '#after');
        Observer.Expect('l10', 'MR,TM,EM r=H1|40000|30|after|4 x=H1|40000|30|D|4');
        Observer.Expect('l11', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|after|4 H1|50000|0|t|5 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Middle_Fresh_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ r=H1|20000|40|B|9 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 20000 B 2');
        Observer.Expect('l4', 'VD r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 20000 z 2');
        Observer.Expect('l7', 'MR,TM,EM r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 30000 C 3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Middle_AfterEdit_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|20000|40|e|2 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=H1|20000|40|e|9 x=H1|20000|40|e|2');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 20000 B 2');
        Observer.Expect('l6', 'VD r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 20000 z 2');
        Observer.Expect('l9', 'MR,TM,EM r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 30000 C 3');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Middle_Fresh_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ,MR,TM,EM r=H1|20000|40|B|9 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 20000 B 9');
        Observer.Expect('l4', 'VD r=H1|20000|40|z|9 x=H1|20000|40|B|9');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 20000 z 9');
        Observer.Expect('l7', 'MR,TM,EM r=H1|20000|40|z|9 x=H1|20000|40|B|9');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 30000 C 3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|9 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Middle_AfterEdit_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|20000|40|e|2 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ,MR,TM,EM r=H1|20000|40|e|9 x=H1|20000|40|e|2');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 20000 e 9');
        Observer.Expect('l6', 'VD r=H1|20000|40|z|9 x=H1|20000|40|e|9');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 20000 z 9');
        Observer.Expect('l9', 'MR,TM,EM r=H1|20000|40|z|9 x=H1|20000|40|e|9');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 30000 C 3');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|9 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Last_Fresh_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ r=H1|40000|30|D|9 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 40000 D 4');
        Observer.Expect('l4', 'VD r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 40000 z 4');
        Observer.Expect('l7', 'MR,TM,EM r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 0  0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Last_AfterEdit_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|40000|30|e|4 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=H1|40000|30|e|9 x=H1|40000|30|e|4');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 40000 D 4');
        Observer.Expect('l6', 'VD r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 40000 z 4');
        Observer.Expect('l9', 'MR,TM,EM r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 0  0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Last_Fresh_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ,MR,TM,EM r=H1|40000|30|D|9 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 40000 D 9');
        Observer.Expect('l4', 'VD r=H1|40000|30|z|9 x=H1|40000|30|D|9');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 40000 z 9');
        Observer.Expect('l7', 'MR,TM,EM r=H1|40000|30|z|9 x=H1|40000|30|D|9');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 0  0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|9 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Last_AfterEdit_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|40000|30|e|4 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ,MR,TM,EM r=H1|40000|30|e|9 x=H1|40000|30|e|4');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 40000 e 9');
        Observer.Expect('l6', 'VD r=H1|40000|30|z|9 x=H1|40000|30|e|9');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 40000 z 9');
        Observer.Expect('l9', 'MR,TM,EM r=H1|40000|30|z|9 x=H1|40000|30|e|9');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 0  0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|9 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Middle_Fresh_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ r=H1|20000|40|B|9 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 20000 B 2');
        Observer.Expect('l4', 'VD r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 20000 z 2');
        Observer.Expect('l7', 'MR,TM,EM r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 30000 C 3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Middle_AfterEdit_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|20000|40|e|2 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=H1|20000|40|e|9 x=H1|20000|40|e|2');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 20000 B 2');
        Observer.Expect('l6', 'VD r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 20000 z 2');
        Observer.Expect('l9', 'MR,TM,EM r=H1|20000|40|z|2 x=H1|20000|40|B|2');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 30000 C 3');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Middle_Fresh_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ,MR,TM,EM r=H1|20000|40|B|9 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 20000 B 9');
        Observer.Expect('l4', 'VD r=H1|20000|40|z|9 x=H1|20000|40|B|9');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 20000 z 9');
        Observer.Expect('l7', 'MR,TM,EM r=H1|20000|40|z|9 x=H1|20000|40|B|9');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 30000 C 3');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|9 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Middle_AfterEdit_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|20000|40|e|2 x=H1|20000|40|B|2');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ,MR,TM,EM r=H1|20000|40|e|9 x=H1|20000|40|e|2');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 20000 e 9');
        Observer.Expect('l6', 'VD r=H1|20000|40|z|9 x=H1|20000|40|e|9');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 20000 z 9');
        Observer.Expect('l9', 'MR,TM,EM r=H1|20000|40|z|9 x=H1|20000|40|e|9');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 30000 C 3');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|z|9 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Last_Fresh_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ r=H1|40000|30|D|9 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 40000 D 4');
        Observer.Expect('l4', 'VD r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 40000 z 4');
        Observer.Expect('l7', 'MR,TM,EM r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 0  0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdFalse_Last_AfterEdit_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdNoF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|40000|30|e|4 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=H1|40000|30|e|9 x=H1|40000|30|e|4');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 40000 D 4');
        Observer.Expect('l6', 'VD r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 40000 z 4');
        Observer.Expect('l9', 'MR,TM,EM r=H1|40000|30|z|4 x=H1|40000|30|D|4');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 0  0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Last_Fresh_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VQ,MR,TM,EM r=H1|40000|30|D|9 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#upd');
        Observer.Expect('l3', '#on 40000 D 9');
        Observer.Expect('l4', 'VD r=H1|40000|30|z|9 x=H1|40000|30|D|9');
        Observer.Expect('l5', '#descr2');
        Observer.Expect('l6', '#on 40000 z 9');
        Observer.Expect('l7', 'MR,TM,EM r=H1|40000|30|z|9 x=H1|40000|30|D|9');
        Observer.Expect('l8', '#next true');
        Observer.Expect('l9', '#on 0  0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|9 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure UpdTrue_Last_AfterEdit_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.DescrF.SetValue('e');
        QxsLog.Step('descr');
        Host.Lines.UpdYesF.SetValue(9);
        QxsLog.Step('upd');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Lines.DescrF.SetValue('z');
        QxsLog.Step('descr2');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        if Host.Lines.Next() then QxsLog.Step('next true') else QxsLog.Step('next false');
        QxsLog.Step('on ' + Host.Lines.LineF.Value() + ' ' + Host.Lines.DescrF.Value() + ' ' + Host.Lines.QtyF.Value());
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', 'VD r=H1|40000|30|e|4 x=H1|40000|30|D|4');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ,MR,TM,EM r=H1|40000|30|e|9 x=H1|40000|30|e|4');
        Observer.Expect('l4', '#upd');
        Observer.Expect('l5', '#on 40000 e 9');
        Observer.Expect('l6', 'VD r=H1|40000|30|z|9 x=H1|40000|30|e|9');
        Observer.Expect('l7', '#descr2');
        Observer.Expect('l8', '#on 40000 z 9');
        Observer.Expect('l9', 'MR,TM,EM r=H1|40000|30|z|9 x=H1|40000|30|e|9');
        Observer.Expect('l10', '#next true');
        Observer.Expect('l11', '#on 0  0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|z|9 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Plain_WithRows_Card()
    var
        Host: TestPage "TBL QXS Prov Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVL r=H1|10000|50000||0 x=H1|10000|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|10000|50000||0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVD r=H1|10000|50000|a|0 x=H1|10000|50000||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'SVQ r=H1|10000|50000|a|3 x=H1|10000|50000|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'SVD r=H1|10000|50000|b|3 x=H1|10000|50000|a|3');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'SMR,STM,SEM r=H1|10000|50000|b|3 x=H1|10000|50000||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|10000|50000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Plain_NoRows_Card()
    var
        Host: TestPage "TBL QXS Prov Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVL r=H1|20000|50000||0 x=H1|20000|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|20000|50000||0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVD r=H1|20000|50000|a|0 x=H1|20000|50000||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'SVQ r=H1|20000|50000|a|3 x=H1|20000|50000|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'SVD r=H1|20000|50000|b|3 x=H1|20000|50000|a|3');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'SMR,STM,SEM r=H1|20000|50000|b|3 x=H1|20000|50000||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|20000|50000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Split_WithRows_Card()
    var
        Host: TestPage "TBL QXS ProvSplit Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVD r=H1|10000|0|a|0 x=H1|10000|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|10000|15000|a|0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVQ r=H1|10000|15000|a|3 x=H1|10000|15000|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'SVD r=H1|10000|15000|b|3 x=H1|10000|15000|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'SMR,STM,SEM r=H1|10000|15000|b|3 x=H1|10000|15000|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|15000|b|3 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Split_NoRows_Card()
    var
        Host: TestPage "TBL QXS ProvSplit Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVD r=H1|20000|0|a|0 x=H1|20000|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|20000|20000|a|0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVQ r=H1|20000|20000|a|3 x=H1|20000|20000|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'SVD r=H1|20000|20000|b|3 x=H1|20000|20000|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'SMR,STM,SEM r=H1|20000|20000|b|3 x=H1|20000|20000|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|20000|20000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Plain_WithRows_Doc()
    var
        Host: TestPage "TBL QXS Prov Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVL r=H1|10000|50000||0 x=H1|10000|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|10000|50000||0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVD r=H1|10000|50000|a|0 x=H1|10000|50000||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'SVQ r=H1|10000|50000|a|3 x=H1|10000|50000|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'SVD r=H1|10000|50000|b|3 x=H1|10000|50000|a|3');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'SMR,STM,SEM r=H1|10000|50000|b|3 x=H1|10000|50000||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|10000|50000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Plain_NoRows_Doc()
    var
        Host: TestPage "TBL QXS Prov Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVL r=H1|20000|50000||0 x=H1|20000|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|20000|50000||0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVD r=H1|20000|50000|a|0 x=H1|20000|50000||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'SVQ r=H1|20000|50000|a|3 x=H1|20000|50000|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'SVD r=H1|20000|50000|b|3 x=H1|20000|50000|a|3');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'SMR,STM,SEM r=H1|20000|50000|b|3 x=H1|20000|50000||0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|20000|50000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Split_WithRows_Doc()
    var
        Host: TestPage "TBL QXS ProvSplit Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVD r=H1|10000|0|a|0 x=H1|10000|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|10000|15000|a|0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVQ r=H1|10000|15000|a|3 x=H1|10000|15000|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'SVD r=H1|10000|15000|b|3 x=H1|10000|15000|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'SMR,STM,SEM r=H1|10000|15000|b|3 x=H1|10000|15000|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|15000|b|3 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Prov_Split_NoRows_Doc()
    var
        Host: TestPage "TBL QXS ProvSplit Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.First();
        Host.Lines.Next();
        QxsLog.Reset();
        Host.SubLines.New();
        QxsLog.Step('new');
        Host.SubLines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.SubLines.QtyF.SetValue(3);
        QxsLog.Step('qty');
        Host.SubLines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'SVD r=H1|20000|0|a|0 x=H1|20000|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'SIR,STI,SEI r=H1|20000|20000|a|0 x=H1|10000|10000|S1|0');
        Observer.Expect('l5', 'SVQ r=H1|20000|20000|a|3 x=H1|20000|20000|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'SVD r=H1|20000|20000|b|3 x=H1|20000|20000|a|3');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'SMR,STM,SEM r=H1|20000|20000|b|3 x=H1|20000|20000|a|0');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0 s:H1|20000|20000|b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_PassedRows_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H4');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H4');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H4|50000|0||0 x=H4|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H4|50000|0||0 x=H3|10000|1||1');
        Observer.Expect('l5', 'VD r=H4|50000|0|a|0 x=H4|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H4|50000|0|a|1 x=H4|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H4|50000|0|b|1 x=H4|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H4|50000|0|b|2 x=H4|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H4|50000|0|b|2 x=H4|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H4|50000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_NoneBefore_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H0');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H0|50000|0||0 x=H0|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H0|50000|0||0 x=H0|0|0||0');
        Observer.Expect('l5', 'VD r=H0|50000|0|a|0 x=H0|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H0|50000|0|a|1 x=H0|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H0|50000|0|b|1 x=H0|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H0|50000|0|b|2 x=H0|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H0|50000|0|b|2 x=H0|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H0|50000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_AfterLast_Card()
    var
        Host: TestPage "TBL QXS Plain Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|50000|0|a|1 x=H1|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H1|50000|0|b|1 x=H1|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H1|50000|0|b|2 x=H1|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H1|50000|0|b|2 x=H1|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|2 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_PassedRows_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H4');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H4');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H4|0|0|a|0 x=H4|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H4|20000|0|a|0 x=H3|10000|1||1');
        Observer.Expect('l5', 'VQ r=H4|20000|0|a|1 x=H4|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H4|20000|0|b|1 x=H4|20000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H4|20000|0|b|2 x=H4|20000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H4|20000|0|b|2 x=H4|20000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H4|20000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_NoneBefore_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H0');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H0|0|0|a|0 x=H0|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H0|20000|0|a|0 x=H0|0|0||0');
        Observer.Expect('l5', 'VQ r=H0|20000|0|a|1 x=H0|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H0|20000|0|b|1 x=H0|20000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H0|20000|0|b|2 x=H0|20000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H0|20000|0|b|2 x=H0|20000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H0|20000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_AfterLast_Card()
    var
        Host: TestPage "TBL QXS Split Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VQ r=H1|50000|0|a|1 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H1|50000|0|b|1 x=H1|50000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H1|50000|0|b|2 x=H1|50000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H1|50000|0|b|2 x=H1|50000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|2 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_PassedRows_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H4');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H4');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H4|50000|0||0 x=H4|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H4|50000|0||0 x=H3|10000|1||1');
        Observer.Expect('l5', 'VD r=H4|50000|0|a|0 x=H4|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H4|50000|0|a|1 x=H4|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H4|50000|0|b|1 x=H4|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H4|50000|0|b|2 x=H4|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H4|50000|0|b|2 x=H4|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H4|50000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_NoneBefore_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H0');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H0|50000|0||0 x=H0|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H0|50000|0||0 x=H0|0|0||0');
        Observer.Expect('l5', 'VD r=H0|50000|0|a|0 x=H0|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H0|50000|0|a|1 x=H0|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H0|50000|0|b|1 x=H0|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H0|50000|0|b|2 x=H0|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H0|50000|0|b|2 x=H0|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H0|50000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Plain_AfterLast_Doc()
    var
        Host: TestPage "TBL QXS Plain Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxsLog.Step('line');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VL r=H1|50000|0||0 x=H1|0|0||0');
        Observer.Expect('l3', '#line');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0||0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VD r=H1|50000|0|a|0 x=H1|50000|0||0');
        Observer.Expect('l6', '#descr');
        Observer.Expect('l7', 'VQ r=H1|50000|0|a|1 x=H1|50000|0|a|0');
        Observer.Expect('l8', '#qty');
        Observer.Expect('l9', 'VD r=H1|50000|0|b|1 x=H1|50000|0|a|1');
        Observer.Expect('l10', '#descr2');
        Observer.Expect('l11', 'VQ r=H1|50000|0|b|2 x=H1|50000|0|b|1');
        Observer.Expect('l12', '#qty2');
        Observer.Expect('l13', 'MR,TM,EM r=H1|50000|0|b|2 x=H1|50000|0||0');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|2 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_PassedRows_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H4');
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H4');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H4|0|0|a|0 x=H4|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H4|20000|0|a|0 x=H3|10000|1||1');
        Observer.Expect('l5', 'VQ r=H4|20000|0|a|1 x=H4|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H4|20000|0|b|1 x=H4|20000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H4|20000|0|b|2 x=H4|20000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H4|20000|0|b|2 x=H4|20000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H4|20000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_NoneBefore_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H0');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H0|0|0|a|0 x=H0|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H0|20000|0|a|0 x=H0|0|0||0');
        Observer.Expect('l5', 'VQ r=H0|20000|0|a|1 x=H0|20000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H0|20000|0|b|1 x=H0|20000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H0|20000|0|b|2 x=H0|20000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H0|20000|0|b|2 x=H0|20000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H0|20000|0|b|2');
        Observer.Verify();
    end;

    [Test]
    procedure Second_Split_AfterLast_Doc()
    var
        Host: TestPage "TBL QXS Split Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Last();
        QxsLog.Reset();
        Host.Lines.New();
        QxsLog.Step('new');
        Host.Lines.DescrF.SetValue('a');
        QxsLog.Step('descr');
        Host.Lines.QtyF.SetValue(1);
        QxsLog.Step('qty');
        Host.Lines.DescrF.SetValue('b');
        QxsLog.Step('descr2');
        Host.Lines.QtyF.SetValue(2);
        QxsLog.Step('qty2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('H1');
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'VD r=H1|0|0|a|0 x=H1|0|0||0');
        Observer.Expect('l3', '#descr');
        Observer.Expect('l4', 'IR,TI,EI r=H1|50000|0|a|0 x=H1|40000|30|D|4');
        Observer.Expect('l5', 'VQ r=H1|50000|0|a|1 x=H1|50000|0|a|0');
        Observer.Expect('l6', '#qty');
        Observer.Expect('l7', 'VD r=H1|50000|0|b|1 x=H1|50000|0|a|1');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'VQ r=H1|50000|0|b|2 x=H1|50000|0|b|1');
        Observer.Expect('l10', '#qty2');
        Observer.Expect('l11', 'MR,TM,EM r=H1|50000|0|b|2 x=H1|50000|0|a|0');
        Observer.Expect('l12', '#close');
        Observer.Expect('stored', 'H1|10000|20|A|1 H1|20000|40|B|2 H1|30000|10|C|3 H1|40000|30|D|4 H1|50000|0|b|2 s:H1|10000|10000|S1|0 s:H1|10000|20000|S2|0');
        Observer.Verify();
    end;

    [Test]
    procedure Temp_Card()
    var
        Host: TestPage "TBL QXS Temp Card";
    begin
        Initialize();
        QxsLog.Reset();
        Host.OpenEdit();
        Host.DescrF.SetValue('n');
        QxsLog.Step('descr');
        Host.QtyF.SetValue(9);
        QxsLog.Step('qty');
        Host.Next();
        QxsLog.Step('next');
        Host.DescrF.SetValue('m');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('T');
        Observer.Expect('l1', 'VD r=T|10000|0|n|1 x=T|10000|0|ONE|1');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=T|10000|0|n|9 x=T|10000|0|n|1');
        Observer.Expect('l4', '#qty');
        Observer.Expect('l5', 'MR,TM,EM r=T|10000|0|n|9 x=T|10000|0|ONE|1');
        Observer.Expect('l6', '#next');
        Observer.Expect('l7', 'VD r=T|20000|0|m|2 x=T|20000|0|TWO|2');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'MR,TM,EM r=T|20000|0|m|2 x=T|20000|0|TWO|2');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', '');
        Observer.Verify();
    end;

    [Test]
    procedure Temp_List()
    var
        Host: TestPage "TBL QXS Temp List";
    begin
        Initialize();
        QxsLog.Reset();
        Host.OpenEdit();
        Host.First();
        Host.DescrF.SetValue('n');
        QxsLog.Step('descr');
        Host.QtyF.SetValue(9);
        QxsLog.Step('qty');
        Host.Next();
        QxsLog.Step('next');
        Host.DescrF.SetValue('m');
        QxsLog.Step('descr2');
        Host.Close();
        QxsLog.Step('close');
        ObserveAll('T');
        Observer.Expect('l1', 'VD r=T|10000|0|n|1 x=T|10000|0|ONE|1');
        Observer.Expect('l2', '#descr');
        Observer.Expect('l3', 'VQ r=T|10000|0|n|9 x=T|10000|0|n|1');
        Observer.Expect('l4', '#qty');
        Observer.Expect('l5', 'MR,TM,EM r=T|10000|0|n|9 x=T|10000|0|ONE|1');
        Observer.Expect('l6', '#next');
        Observer.Expect('l7', 'VD r=T|20000|0|m|2 x=T|20000|0|TWO|2');
        Observer.Expect('l8', '#descr2');
        Observer.Expect('l9', 'MR,TM,EM r=T|20000|0|m|2 x=T|20000|0|TWO|2');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', '');
        Observer.Verify();
    end;

    local procedure Initialize()
    var
        QxsLine: Record "TBL QXS Line";
        QxsSub: Record "TBL QXS Sub";
        Head: Record "TBL QXP Head";
        i: Integer;
    begin
        QxsLine.DeleteAll(false);
        QxsSub.DeleteAll(false);
        Head.DeleteAll(false);
        SeedHead('H0');
        SeedHead('H1');
        SeedHead('H2');
        SeedHead('H3');
        SeedHead('H4');
        Seed('H1', 10000, 20, 'A', 1);
        Seed('H1', 20000, 40, 'B', 2);
        Seed('H1', 30000, 10, 'C', 3);
        Seed('H1', 40000, 30, 'D', 4);
        Seed('H2', 10000, 0, 'E', 7);
        for i := 1 to 25 do
            Seed('H3', i * 10000, i, '', i);
        SeedSub('H1', 10000, 10000, 'S1');
        SeedSub('H1', 10000, 20000, 'S2');
        QxsLog.Reset();
    end;

    local procedure SeedHead(CodeValue: Code[10])
    var
        Head: Record "TBL QXP Head";
    begin
        Head.Init();
        Head.Code := CodeValue;
        Head.Insert(false);
    end;

    local procedure Seed(HeadCode: Code[10]; LineNo: Integer; SeqNo: Integer; DescrText: Text[30]; QtyValue: Integer)
    var
        QxsLine: Record "TBL QXS Line";
    begin
        QxsLine.Init();
        QxsLine."Head Code" := HeadCode;
        QxsLine."Line No." := LineNo;
        QxsLine."Seq No." := SeqNo;
        QxsLine.Descr := DescrText;
        QxsLine.Qty := QtyValue;
        QxsLine.Insert(false);
    end;

    local procedure SeedSub(HeadCode: Code[10]; Parent: Integer; LineNo: Integer; DescrText: Text[30])
    var
        QxsSub: Record "TBL QXS Sub";
    begin
        QxsSub.Init();
        QxsSub."Head Code" := HeadCode;
        QxsSub."Parent Line" := Parent;
        QxsSub."Line No." := LineNo;
        QxsSub.Descr := DescrText;
        QxsSub.Insert(false);
    end;

    // The log lines, then the stored rows of one host row (the last five).
    local procedure ObserveAll(HeadCode: Code[10])
    var
        QxsLine: Record "TBL QXS Line";
        QxsSub: Record "TBL QXS Sub";
        Stored: List of [Text];
        Result: Text;
        i: Integer;
    begin
        for i := 1 to QxsLog.Count() do
            Observer.Observe('l' + Format(i), QxsLog.Line(i));
        QxsLine.SetRange("Head Code", HeadCode);
        if QxsLine.FindSet() then
            repeat
                Stored.Add(QxsLog.Row(QxsLine));
            until QxsLine.Next() = 0;
        QxsSub.SetRange("Head Code", HeadCode);
        if QxsSub.FindSet() then
            repeat
                Stored.Add('s:' + QxsLog.SubRow(QxsSub));
            until QxsSub.Next() = 0;
        for i := 1 to Stored.Count() do
            if i > Stored.Count() - 7 then
                Result += Stored.Get(i) + ' ';
        Observer.Observe('stored', Result.TrimEnd());
    end;

    [TryFunction]
    local procedure TryTypeCard(var Host: TestPage "TBL QXS Plain Card")
    begin
        Host.Lines.LineF.SetValue(50000);
        Host.Lines.DescrF.SetValue('t');
        Host.Lines.QtyF.SetValue(5);
        Host.Lines.Previous();
    end;

    [TryFunction]
    local procedure TryTypeFailCard(var Host: TestPage "TBL QXS Plain Card")
    begin
        Host.Lines.LineF.SetValue(50000);
        Host.Lines.DescrF.SetValue('t');
        Host.Lines.QtyF.SetValue(5);
        Host.Lines.Previous();
        Error('boom');
    end;

    [TryFunction]
    local procedure TryTypeDoc(var Host: TestPage "TBL QXS Plain Doc")
    begin
        Host.Lines.LineF.SetValue(50000);
        Host.Lines.DescrF.SetValue('t');
        Host.Lines.QtyF.SetValue(5);
        Host.Lines.Previous();
    end;

    [TryFunction]
    local procedure TryTypeFailDoc(var Host: TestPage "TBL QXS Plain Doc")
    begin
        Host.Lines.LineF.SetValue(50000);
        Host.Lines.DescrF.SetValue('t');
        Host.Lines.QtyF.SetValue(5);
        Host.Lines.Previous();
        Error('boom');
    end;
}
