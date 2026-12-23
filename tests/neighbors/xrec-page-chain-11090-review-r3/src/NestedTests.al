// Cells: outer operation x inner operation x view property read on xRec. Each expects the one view (xRec as Rec).
codeunit 52323 "NB3 Nested Tests"
{
    Subtype = Test;

    local procedure Init(Inner: Text; View: Text)
    var
        A: Record "NB3 Outer";
        B: Record "NB3 Inner";
        Nest: Codeunit "NB3 Nest";
    begin
        Nest.Set('', '');
        A.DeleteAll();
        B.DeleteAll();
        A.Id := 1;
        A.Insert();
        B.Id := 1;
        B.Name := 'N1';
        B.Insert();
        Nest.Set(Inner, View);
    end;

    local procedure Check(Expected: Text)
    var
        Nest: Codeunit "NB3 Nest";
    begin
        if Nest.GetSeen() <> Expected then
            Error('got [%1] expected [%2]', Nest.GetSeen(), Expected);
    end;

    [Test]
    procedure Direct_Del_Key()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'KEY');
        Nest.RunInner();
        Check('Name');
    end;

    [Test]
    procedure Direct_Del_Desc()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'DESC');
        Nest.RunInner();
        Check(Format(false));
    end;

    [Test]
    procedure Direct_Del_Marked()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'MARKED');
        Nest.RunInner();
        Check(Format(true));
    end;

    [Test]
    procedure Direct_Ins_Key()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'KEY');
        Nest.RunInner();
        Check('Name');
    end;

    [Test]
    procedure Direct_Ins_Desc()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'DESC');
        Nest.RunInner();
        Check(Format(false));
    end;

    [Test]
    procedure Direct_Ins_Marked()
    var
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'MARKED');
        Nest.RunInner();
        Check(Format(true));
    end;

    [Test]
    procedure DeleteAll_Del_Key()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'KEY');
        A.DeleteAll(true);
        Check('Name');
    end;

    [Test]
    procedure DeleteAll_Del_Desc()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'DESC');
        A.DeleteAll(true);
        Check(Format(false));
    end;

    [Test]
    procedure DeleteAll_Del_Marked()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'MARKED');
        A.DeleteAll(true);
        Check(Format(true));
    end;

    [Test]
    procedure DeleteAll_Ins_Key()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'KEY');
        A.DeleteAll(true);
        Check('Name');
    end;

    [Test]
    procedure DeleteAll_Ins_Desc()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'DESC');
        A.DeleteAll(true);
        Check(Format(false));
    end;

    [Test]
    procedure DeleteAll_Ins_Marked()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'MARKED');
        A.DeleteAll(true);
        Check(Format(true));
    end;

    [Test]
    procedure ModifyAll_Del_Key()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'KEY');
        A.ModifyAll(Amount, 5, true);
        Check('Name');
    end;

    [Test]
    procedure ModifyAll_Del_Desc()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'DESC');
        A.ModifyAll(Amount, 5, true);
        Check(Format(false));
    end;

    [Test]
    procedure ModifyAll_Del_Marked()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'MARKED');
        A.ModifyAll(Amount, 5, true);
        Check(Format(true));
    end;

    [Test]
    procedure ModifyAll_Ins_Key()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'KEY');
        A.ModifyAll(Amount, 5, true);
        Check('Name');
    end;

    [Test]
    procedure ModifyAll_Ins_Desc()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'DESC');
        A.ModifyAll(Amount, 5, true);
        Check(Format(false));
    end;

    [Test]
    procedure ModifyAll_Ins_Marked()
    var
        A: Record "NB3 Outer";
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'MARKED');
        A.ModifyAll(Amount, 5, true);
        Check(Format(true));
    end;

    [Test]
    procedure RecRef_Del_Key()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'KEY');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check('Name');
    end;

    [Test]
    procedure RecRef_Del_Desc()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'DESC');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check(Format(false));
    end;

    [Test]
    procedure RecRef_Del_Marked()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('DEL', 'MARKED');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check(Format(true));
    end;

    [Test]
    procedure RecRef_Ins_Key()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'KEY');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check('Name');
    end;

    [Test]
    procedure RecRef_Ins_Desc()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'DESC');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check(Format(false));
    end;

    [Test]
    procedure RecRef_Ins_Marked()
    var
        Ref: RecordRef;
        Nest: Codeunit "NB3 Nest";
    begin
        Init('INS', 'MARKED');
        Ref.Open(Database::"NB3 Outer");
        Ref.FindFirst();
        Ref.Delete(true);
        Check(Format(true));
    end;
}
