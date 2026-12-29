// Each test codeunit works on its own installed row (its number in `Row`), so no test sees what another one wrote.
table 77240 "NBC Row"
{
    fields { field(1; Id; Integer) { } field(2; Qty; Integer) { } field(3; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.Seen_(Rec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NBC Log";
    begin
        Log.Seen_(Rec);
    end;
}

table 77241 "NBC Parent"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 77242 "NBC Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Parent; Code[10]) { TableRelation = "NBC Parent"; }
        field(3; Content; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// The relation field is part of the key: the cascade renames the row and raises OnAfterRenameEvent.
table 77243 "NBC Child Key"
{
    fields
    {
        field(1; Parent; Code[10]) { TableRelation = "NBC Parent"; }
        field(2; Id; Integer) { }
        field(3; Content; Blob) { }
    }
    keys { key(PK; Parent, Id) { Clustered = true; } }
}

codeunit 77240 "NBC Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        Mode: Text;

    procedure Start(NewMode: Text)
    begin
        Seen := '';
        Mode := NewMode;
    end;

    procedure Get(): Text
    begin
        exit(Seen);
    end;

    procedure Current(): Text
    begin
        exit(Mode);
    end;

    procedure Note(HasValue: Boolean; Length: Integer)
    begin
        Seen += StrSubstNo('%1/%2;', HasValue, Length);
    end;

    procedure Seen_(var Row: Record "NBC Row")
    var
        Data: Codeunit "NBC Data";
        I: InStream;
        T: Text;
    begin
        // In the subscriber modes the trigger does nothing.
        if Mode in ['subscriber', 'none'] then
            exit;
        Seen += StrSubstNo('%1/%2;', Row.Content.HasValue(), Row.Content.Length());
        case Mode of
            'instream':
                begin
                    Row.Content.CreateInStream(I);
                    I.ReadText(T);
                    Seen += 'instream=' + T + ';';
                end;
            'calcfields':
                begin
                    Row.CalcFields(Content);
                    Row.Content.CreateInStream(I);
                    I.ReadText(T);
                    Seen += StrSubstNo('calc=%1/%2;', T, Row.Content.Length());
                end;
            'get':
                begin
                    Write(Row);
                    Seen += 'row in trigger=' + Data.Stored(Row.Id) + ';';
                end;
            else
                Write(Row);
        end;
    end;

    procedure Write(var Row: Record "NBC Row")
    var
        O: OutStream;
    begin
        Row.Content.CreateOutStream(O);
        O.WriteText('TRIGGERED');
    end;
}

codeunit 77241 "NBC Data"
{
    procedure Stored(Id: Integer) T: Text
    var
        Row: Record "NBC Row";
        I: InStream;
    begin
        if not Row.Get(Id) then
            exit('<no row>');
        Row.CalcFields(Content);
        Row.Content.CreateInStream(I);
        I.ReadText(T);
    end;

    procedure StoredChildKey(ParentCode: Code[10]; Id: Integer) T: Text
    var
        Row: Record "NBC Child Key";
        I: InStream;
    begin
        Row.ChangeCompany('NBC OTHER');
        Row.Get(ParentCode, Id);
        Row.CalcFields(Content);
        Row.Content.CreateInStream(I);
        I.ReadText(T);
    end;

    procedure AddKeyFamily(Id: Integer; ParentCode: Code[10])
    var
        Parent: Record "NBC Parent";
        Child: Record "NBC Child Key";
        O: OutStream;
    begin
        Parent.ChangeCompany('NBC OTHER');
        Child.ChangeCompany('NBC OTHER');
        Parent.Code := ParentCode;
        Parent.Insert();
        Child.Parent := ParentCode;
        Child.Id := Id;
        Child.Content.CreateOutStream(O);
        O.WriteText('installed');
        Child.Insert();
    end;

    procedure StoredChild(Id: Integer) T: Text
    var
        Row: Record "NBC Child";
        I: InStream;
    begin
        Row.ChangeCompany('NBC OTHER');
        Row.Get(Id);
        Row.CalcFields(Content);
        Row.Content.CreateInStream(I);
        I.ReadText(T);
    end;

    procedure Add(Id: Integer)
    var
        Row: Record "NBC Row";
        O: OutStream;
    begin
        Row.Id := Id;
        Row.Content.CreateOutStream(O);
        O.WriteText('installed');
        Row.Insert();
    end;

    procedure AddFamily(Id: Integer; ParentCode: Code[10])
    var
        Parent: Record "NBC Parent";
        Child: Record "NBC Child";
        O: OutStream;
    begin
        Parent.ChangeCompany('NBC OTHER');
        Child.ChangeCompany('NBC OTHER');
        Parent.Code := ParentCode;
        Parent.Insert();
        Child.Id := Id;
        Child.Parent := ParentCode;
        Child.Content.CreateOutStream(O);
        O.WriteText('installed');
        Child.Insert();
    end;
}

codeunit 77242 "NBC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Company: Record Company;
        Data: Codeunit "NBC Data";
        Id: Integer;
    begin
        for Id := 1 to 12 do
            Data.Add(Id);
        Company.Name := 'NBC OTHER';
        Company.Insert();
        Data.AddFamily(1, 'A');
        Data.AddFamily(2, 'C');
        Data.AddKeyFamily(1, 'E');
        Data.AddKeyFamily(2, 'G');
        Data.AddFamily(3, 'I');
        Data.AddKeyFamily(3, 'J');
    end;
}

codeunit 77243 "NBC Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NBC Row", OnAfterModifyEvent, '', false, false)]
    local procedure Modified(var Rec: Record "NBC Row")
    var
        Log: Codeunit "NBC Log";
    begin
        if Log.Current() = 'subscriber' then
            Log.Write(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NBC Row", OnAfterDeleteEvent, '', false, false)]
    local procedure Deleted(var Rec: Record "NBC Row")
    var
        Log: Codeunit "NBC Log";
    begin
        if Log.Current() = 'subscriber' then
            Log.Write(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NBC Child", OnAfterModifyEvent, '', false, false)]
    local procedure ChildModified(var Rec: Record "NBC Child"; var xRec: Record "NBC Child")
    var
        Log: Codeunit "NBC Log";
        O: OutStream;
    begin
        case Log.Current() of
            'rec':
                Rec.Content.CreateOutStream(O);
            'xrec':
                xRec.Content.CreateOutStream(O);
            'read':
                begin
                    Log.Note(Rec.Content.HasValue(), Rec.Content.Length());
                    Log.Note(xRec.Content.HasValue(), xRec.Content.Length());
                    exit;
                end;
            else
                exit;
        end;
        O.WriteText('TRIGGERED');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NBC Child Key", OnAfterRenameEvent, '', false, false)]
    local procedure ChildKeyRenamed(var Rec: Record "NBC Child Key"; var xRec: Record "NBC Child Key")
    var
        Log: Codeunit "NBC Log";
        O: OutStream;
    begin
        case Log.Current() of
            'reckey':
                Rec.Content.CreateOutStream(O);
            'xreckey':
                xRec.Content.CreateOutStream(O);
            'readkey':
                begin
                    Log.Note(Rec.Content.HasValue(), Rec.Content.Length());
                    Log.Note(xRec.Content.HasValue(), xRec.Content.Length());
                    exit;
                end;
            else
                exit;
        end;
        O.WriteText('TRIGGERED');
    end;
}

codeunit 77244 "NBC ModifyAll Rolled Back"
{
    Subtype = Test;

    [Test]
    procedure ModifyAllTriggerRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('write');
        asserterror Fails();
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(1));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.SetRange(Id, 1);
        Row.ModifyAll(Qty, 1, true);
        Error('stop');
    end;
}

codeunit 77245 "NBC DeleteAll Rolled Back"
{
    Subtype = Test;

    [Test]
    procedure DeleteAllTriggerRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('write');
        asserterror Fails();
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(2));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.SetRange(Id, 2);
        Row.DeleteAll(true);
        Error('stop');
    end;
}

codeunit 77246 "NBC ModifyAll Kept"
{
    Subtype = Test;

    [Test]
    procedure ModifyAllTriggerWriteIsStored()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('write');
        Row.SetRange(Id, 3);
        Row.ModifyAll(Qty, 1, true);
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(3));
    end;
}

codeunit 77247 "NBC InStream In Trigger"
{
    Subtype = Test;

    [Test]
    procedure TriggerReadsWithoutCalcFields()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('instream');
        Row.SetRange(Id, 4);
        Row.ModifyAll(Qty, 1, true);
        Error('modifyall %1', Log.Get());
    end;

    [Test]
    procedure DeleteTriggerReadsWithoutCalcFields()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('instream');
        Row.SetRange(Id, 4);
        Row.DeleteAll(true);
        Error('deleteall %1', Log.Get());
    end;
}

codeunit 77248 "NBC CalcFields In Trigger"
{
    Subtype = Test;

    [Test]
    procedure TriggerCalculatesTheBlob()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('calcfields');
        Row.SetRange(Id, 5);
        Row.ModifyAll(Qty, 1, true);
        Error('modifyall %1', Log.Get());
    end;

    [Test]
    procedure DeleteTriggerCalculatesTheBlob()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('calcfields');
        Row.SetRange(Id, 5);
        Row.DeleteAll(true);
        Error('deleteall %1', Log.Get());
    end;
}

codeunit 77249 "NBC Get Inside Trigger"
{
    Subtype = Test;

    [Test]
    procedure TriggerGetsTheRowBeforeTheModify()
    var
        Row: Record "NBC Row";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('get');
        Row.SetRange(Id, 6);
        Row.ModifyAll(Qty, 1, true);
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(6));
    end;
}

codeunit 77250 "NBC Get Then Modify"
{
    Subtype = Test;

    [Test]
    procedure GetThenModifyRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('write');
        asserterror Fails();
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(7));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.Get(7);
        Row.Qty := 1;
        Row.Modify(true);
        Error('stop');
    end;
}

codeunit 77251 "NBC ModifyAll Subscriber"
{
    Subtype = Test;

    [Test]
    procedure ModifyAllWithoutTriggerSubscriberRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('subscriber');
        asserterror Fails();
        Error('stored %1', Data.Stored(8));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.SetRange(Id, 8);
        Row.ModifyAll(Qty, 1, false);
        Error('stop');
    end;
}

codeunit 77252 "NBC DeleteAll Subscriber"
{
    Subtype = Test;

    [Test]
    procedure DeleteAllWithoutTriggerSubscriberRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('subscriber');
        asserterror Fails();
        Error('stored %1', Data.Stored(9));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.SetRange(Id, 9);
        Row.DeleteAll(false);
        Error('stop');
    end;
}

codeunit 77253 "NBC RecordRef DeleteAll"
{
    Subtype = Test;

    [Test]
    procedure RecordRefDeleteAllRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('write');
        asserterror Fails();
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(10));
    end;

    local procedure Fails()
    var
        Ref: RecordRef;
        IdRef: FieldRef;
    begin
        Ref.Open(Database::"NBC Row");
        IdRef := Ref.Field(1);
        IdRef.SetRange(10);
        Ref.DeleteAll(true);
        Error('stop');
    end;
}

codeunit 77254 "NBC Own Row"
{
    Subtype = Test;

    [Test]
    procedure ModifyAllOnACommittedRowRolledBack()
    var
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Data.Add(20);
        Commit();
        Log.Start('write');
        asserterror Fails();
        Error('trigger saw %1 stored %2', Log.Get(), Data.Stored(20));
    end;

    local procedure Fails()
    var
        Row: Record "NBC Row";
    begin
        Row.SetRange(Id, 20);
        Row.ModifyAll(Qty, 1, true);
        Error('stop');
    end;
}

codeunit 77255 "NBC Temporary"
{
    Subtype = Test;

    [Test]
    procedure TemporaryModifyAllTriggerWrite()
    var
        Row: Record "NBC Row" temporary;
        Log: Codeunit "NBC Log";
        O: OutStream;
        I: InStream;
        T: Text;
    begin
        Row.Id := 1;
        Row.Content.CreateOutStream(O);
        O.WriteText('installed');
        Row.Insert();
        Log.Start('write');
        Row.ModifyAll(Qty, 1, true);
        Row.Get(1);
        Row.CalcFields(Content);
        Row.Content.CreateInStream(I);
        I.ReadText(T);
        Error('trigger saw %1 stored %2', Log.Get(), T);
    end;
}

codeunit 77256 "NBC Rename Writes Rec"
{
    Subtype = Test;

    [Test]
    procedure RenameSubscriberWritesRec()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('rec');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('A');
        Parent.Rename('B');
        Error('stored %1', Data.StoredChild(1));
    end;
}

codeunit 77257 "NBC Rename Writes XRec"
{
    Subtype = Test;

    [Test]
    procedure RenameSubscriberWritesXRec()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('xrec');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('C');
        Parent.Rename('D');
        Error('stored %1', Data.StoredChild(2));
    end;
}

codeunit 77258 "NBC Rename Key Writes Rec"
{
    Subtype = Test;

    [Test]
    procedure KeyRenameSubscriberWritesRec()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('reckey');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('E');
        Parent.Rename('F');
        Error('stored %1', Data.StoredChildKey('F', 1));
    end;

    [Test]
    procedure RenameSubscriberReads()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('read');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('I');
        Parent.Rename('K');
        Error('subscriber saw %1', Log.Get());
    end;

    [Test]
    procedure KeyRenameSubscriberReads()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
    begin
        Log.Start('readkey');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('J');
        Parent.Rename('L');
        Error('subscriber saw %1', Log.Get());
    end;
}

codeunit 77259 "NBC Rename Key Writes XRec"
{
    Subtype = Test;

    [Test]
    procedure KeyRenameSubscriberWritesXRec()
    var
        Parent: Record "NBC Parent";
        Log: Codeunit "NBC Log";
        Data: Codeunit "NBC Data";
    begin
        Log.Start('xreckey');
        Parent.ChangeCompany('NBC OTHER');
        Parent.Get('G');
        Parent.Rename('H');
        Error('stored %1', Data.StoredChildKey('H', 2));
    end;
}
