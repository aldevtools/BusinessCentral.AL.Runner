/// The readers of the loaded fields of a by-value copy that its callee fetched again: LoadFields as a function, as a
/// statement and through a RecordRef, and the row that Delete, Modify and DeleteAll hand their subscribers. The caller reads
/// the row under SetLoadFields(Txt); another variable leaves it unchanged, changes it or deletes it after the fetch.
/// The expected texts are what Business Central 28.5 gave.
table 50180 "BVLR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50180 "BVLR Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Start()
    begin
        Text := '';
    end;

    procedure Add(Part: Text)
    begin
        Text += Part + ';';
    end;

    procedure All(): Text
    begin
        exit(Text);
    end;
}

codeunit 50181 "BVLR Subscribers"
{
    var
        Log: Codeunit "BVLR Log";

    [EventSubscriber(ObjectType::Table, Database::"BVLR Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(var Rec: Record "BVLR Row"; RunTrigger: Boolean)
    begin
        if RunTrigger then
            Log.Add(StrSubstNo('BD %1 %2', Rec.Qty, Rec.Note));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVLR Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "BVLR Row"; RunTrigger: Boolean)
    begin
        if RunTrigger then
            Log.Add(StrSubstNo('AD %1 %2', Rec.Qty, Rec.Note));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVLR Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "BVLR Row"; var xRec: Record "BVLR Row"; RunTrigger: Boolean)
    begin
        if RunTrigger then
            Log.Add(StrSubstNo('BM %1 %2 x %3 %4', Rec.Qty, Rec.Note, xRec.Qty, xRec.Note));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVLR Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "BVLR Row"; var xRec: Record "BVLR Row"; RunTrigger: Boolean)
    begin
        if RunTrigger then
            Log.Add(StrSubstNo('AM %1 %2 x %3 %4', Rec.Qty, Rec.Note, xRec.Qty, xRec.Note));
    end;
}

page 50180 "BVLR Page"
{
    var
        Log: Codeunit "BVLR Log";

    procedure Take(R: Record "BVLR Row"; Act: Text; RowNow: Text; Assign: Boolean)
    var
        Other: Record "BVLR Row";
        Ref: RecordRef;
    begin
        R.Get(1);
        if RowNow <> 'Unchanged' then begin
            Other.Get(1);
            Other.Qty := 30;
            Other.Note := 40;
            if RowNow = 'Changed' then
                Other.Modify()
            else
                Other.Delete();
        end;
        if Assign then
            R.Qty := 5;
        case Act of
            'LoadFieldsCall':
                begin
                    LoadByCall(R);
                    Look(R);
                end;
            'LoadFieldsStatement':
                begin
                    R.LoadFields(Qty);
                    Look(R);
                end;
            'RefLoadFieldsCall':
                begin
                    Ref.GetTable(R);
                    LoadByRef(Ref);
                    Ref.SetTable(R);
                    Look(R);
                end;
            'Delete':
                if not R.Delete(true) then
                    Log.Add('No');
            'Modify':
                if not R.Modify(true) then
                    Log.Add('No');
            'DeleteAll':
                R.DeleteAll(true);
        end;
    end;

    local procedure LoadByCall(var R: Record "BVLR Row")
    var
        Ok: Boolean;
    begin
        Ok := R.LoadFields(Qty);
        Log.Add(Format(Ok, 0, 9));
    end;

    local procedure LoadByRef(var Ref: RecordRef)
    var
        Ok: Boolean;
    begin
        Ok := Ref.LoadFields(3);
        Log.Add(Format(Ok, 0, 9));
    end;

    local procedure Look(var R: Record "BVLR Row")
    begin
        Log.Add(Format(R.AreFieldsLoaded(Qty), 0, 9) + ' ' + Format(R.AreFieldsLoaded(Note), 0, 9));
        Log.Add(Format(R.Qty));
        Log.Add(Format(R.Note));
    end;
}

codeunit 50182 "BVLR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "BVLR Log";

    // These ten are first: main runs them clean, and a test behind a refused one is flagged on main for its order alone.

    [Test]
    procedure Delete_Unchanged()
    begin
        Check('Delete', 'Unchanged', false, 'BD 3 4;AD 3 4;');
    end;

    [Test]
    procedure Delete_Unchanged_Assigned()
    begin
        Check('Delete', 'Unchanged', true, 'BD 5 4;AD 5 4;');
    end;

    [Test]
    procedure Modify_Unchanged()
    begin
        Check('Modify', 'Unchanged', false, 'BM 3 4 x 3 4;AM 3 4 x 3 4;');
    end;

    [Test]
    procedure Modify_Unchanged_Assigned()
    begin
        Check('Modify', 'Unchanged', true, 'BM 5 4 x 5 4;AM 5 4 x 5 4;');
    end;

    [Test]
    procedure Modify_Deleted()
    begin
        Check('Modify', 'Deleted', false, 'BM 3 4 x 3 4;No;');
    end;

    [Test]
    procedure Modify_Deleted_Assigned()
    begin
        Check('Modify', 'Deleted', true, 'BM 5 4 x 5 4;No;');
    end;

    [Test]
    procedure DeleteAll_Unchanged()
    begin
        Check('DeleteAll', 'Unchanged', false, 'BD 3 4;AD 3 4;');
    end;

    [Test]
    procedure DeleteAll_Unchanged_Assigned()
    begin
        Check('DeleteAll', 'Unchanged', true, 'BD 3 4;AD 3 4;');
    end;

    [Test]
    procedure DeleteAll_Changed()
    begin
        Check('DeleteAll', 'Changed', false, 'BD 30 40;AD 30 40;');
    end;

    [Test]
    procedure DeleteAll_Changed_Assigned()
    begin
        Check('DeleteAll', 'Changed', true, 'BD 30 40;AD 30 40;');
    end;

    [Test]
    procedure LoadFieldsCall_Unchanged()
    begin
        Check('LoadFieldsCall', 'Unchanged', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsCall_Unchanged_Assigned()
    begin
        Check('LoadFieldsCall', 'Unchanged', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure LoadFieldsCall_Changed()
    begin
        Check('LoadFieldsCall', 'Changed', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsCall_Changed_Assigned()
    begin
        Check('LoadFieldsCall', 'Changed', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure LoadFieldsCall_Deleted()
    begin
        Check('LoadFieldsCall', 'Deleted', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsCall_Deleted_Assigned()
    begin
        Check('LoadFieldsCall', 'Deleted', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Unchanged()
    begin
        Check('LoadFieldsStatement', 'Unchanged', false, 'true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Unchanged_Assigned()
    begin
        Check('LoadFieldsStatement', 'Unchanged', true, 'true true;5;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Changed()
    begin
        Check('LoadFieldsStatement', 'Changed', false, 'true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Changed_Assigned()
    begin
        Check('LoadFieldsStatement', 'Changed', true, 'true true;5;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Deleted()
    begin
        Check('LoadFieldsStatement', 'Deleted', false, 'true true;3;4;');
    end;

    [Test]
    procedure LoadFieldsStatement_Deleted_Assigned()
    begin
        Check('LoadFieldsStatement', 'Deleted', true, 'true true;5;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Unchanged()
    begin
        Check('RefLoadFieldsCall', 'Unchanged', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Unchanged_Assigned()
    begin
        Check('RefLoadFieldsCall', 'Unchanged', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Changed()
    begin
        Check('RefLoadFieldsCall', 'Changed', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Changed_Assigned()
    begin
        Check('RefLoadFieldsCall', 'Changed', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Deleted()
    begin
        Check('RefLoadFieldsCall', 'Deleted', false, 'true;true true;3;4;');
    end;

    [Test]
    procedure RefLoadFieldsCall_Deleted_Assigned()
    begin
        Check('RefLoadFieldsCall', 'Deleted', true, 'true;true true;5;4;');
    end;

    [Test]
    procedure Delete_Changed()
    begin
        Check('Delete', 'Changed', false, 'BD 3 4;AD 3 4;');
    end;

    [Test]
    procedure Delete_Changed_Assigned()
    begin
        Check('Delete', 'Changed', true, 'BD 5 4;AD 5 4;');
    end;

    [Test]
    procedure Delete_Deleted()
    begin
        Check('Delete', 'Deleted', false, 'BD 3 4;No;');
    end;

    [Test]
    procedure Delete_Deleted_Assigned()
    begin
        Check('Delete', 'Deleted', true, 'BD 5 4;No;');
    end;

    [Test]
    procedure Modify_Changed()
    begin
        Check('Modify', 'Changed', false, 'BM 3 4 x 3 4;AM 3 4 x 3 4;');
    end;

    [Test]
    procedure Modify_Changed_Assigned()
    begin
        Check('Modify', 'Changed', true, 'BM 5 4 x 5 4;AM 5 4 x 5 4;');
    end;

    local procedure Check(Act: Text; RowNow: Text; Assign: Boolean; Want: Text)
    var
        Row: Record "BVLR Row";
        Callee: Page "BVLR Page";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Qty := 3;
        Row.Note := 4;
        Row.Insert();
        Log.Start();
        Clear(Row);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Callee.Take(Row, Act, RowNow, Assign);
        if Log.All() <> Want then
            Error('expected %1, got %2', Want, Log.All());
    end;
}
