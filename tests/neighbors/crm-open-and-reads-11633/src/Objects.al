// Neighbors of RecordRef.Open and the record reads of a table with TableType = CRM (al-runner issue 11633). The corpus file
// CrmRecordRefOpen.al measures the plain shapes; these cross them with a second key, a view, several records, a run in between.
table 50920 "NCO Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            begin
                Amount += 100;
            end;
        }
        field(3; Amount; Integer) { }
        field(4; Entries; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NCO Side" where("Row Id" = field(K), "Entry No." = field("Entry Filter")));
        }
        field(5; "Entry Filter"; Integer) { FieldClass = FlowFilter; }
        field(6; Picture; Blob) { }
        field(7; "Same Kind"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NCO Row" where(Name = field(Name)));
        }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(ByAmount; Amount) { }
    }

    trigger OnInsert()
    begin
        Amount += 1000;
    end;
}

table 50921 "NCO Side"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Row Id"; Guid) { }
        field(3; "Crm Rows"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NCO Row" where(K = field("Row Id")));
        }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50922 "NCO Plain"
{
    Caption = 'A Plain Caption';
    fields
    {
        field(1; K; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50923 "NCO Lib"
{
    // Rows 1 (one, 30), 2 (two, 20) and 3 (three, 10) in the default connection; side entries 1 and 2 for row 1, 3 for row 2.
    procedure Seed()
    var
        Side: Record "NCO Side";
        I: Integer;
    begin
        Connect('A');
        AddRow(1, 'one', 30);
        AddRow(2, 'two', 20);
        AddRow(3, 'three', 10);
        Side.DeleteAll();
        for I := 1 to 3 do begin
            Side."Entry No." := I;
            Side."Row Id" := IdOf((I + 1) div 2);
            Side.Insert();
        end;
    end;

    procedure AddRow(Number: Integer; Name: Text; Amount: Integer)
    var
        Row: Record "NCO Row";
    begin
        Row.K := IdOf(Number);
        Row.Name := CopyStr(Name, 1, 30);
        Row.Amount := Amount;
        Row.Insert();
    end;

    procedure IdOf(Number: Integer) Id: Guid
    begin
        Evaluate(Id, '{00000000-0000-0000-0000-00000000000' + Format(Number) + '}');
    end;

    procedure Connect(Name: Text)
    begin
        Disconnect(Name);
        RegisterTableConnection(TableConnectionType::CRM, Name, '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, Name);
    end;

    procedure Disconnect(Name: Text)
    begin
        if HasTableConnection(TableConnectionType::CRM, Name) then
            UnregisterTableConnection(TableConnectionType::CRM, Name);
    end;

    procedure Same(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;
}

codeunit 50924 "NCO Open In Run"
{
    trigger OnRun()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NCO Row");
        Ref.FindLast();
        Error(Format(Ref.Field(2).Value()));
    end;
}

// The SystemId stands after the 32nd column.
table 50928 "NCO Wide"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; F2; Integer) { }
        field(3; F3; Integer) { }
        field(4; F4; Integer) { }
        field(5; F5; Integer) { }
        field(6; F6; Integer) { }
        field(7; F7; Integer) { }
        field(8; F8; Integer) { }
        field(9; F9; Integer) { }
        field(10; F10; Integer) { }
        field(11; F11; Integer) { }
        field(12; F12; Integer) { }
        field(13; F13; Integer) { }
        field(14; F14; Integer) { }
        field(15; F15; Integer) { }
        field(16; F16; Integer) { }
        field(17; F17; Integer) { }
        field(18; F18; Integer) { }
        field(19; F19; Integer) { }
        field(20; F20; Integer) { }
        field(21; F21; Integer) { }
        field(22; F22; Integer) { }
        field(23; F23; Integer) { }
        field(24; F24; Integer) { }
        field(25; F25; Integer) { }
        field(26; F26; Integer) { }
        field(27; F27; Integer) { }
        field(28; F28; Integer) { }
        field(29; F29; Integer) { }
        field(30; F30; Integer) { }
        field(31; F31; Integer) { }
        field(32; F32; Integer) { }
        field(33; F33; Integer) { }
        field(34; F34; Integer) { }
        field(35; F35; Integer) { }
        field(36; F36; Integer) { }
        field(37; F37; Integer) { }
        field(38; F38; Integer) { }
        field(39; F39; Integer) { }
        field(40; F40; Integer) { }
        field(41; F41; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// The trigger clears the SystemId that Insert was to keep.
table 50929 "NCO Cleared"
{
    TableType = CRM;
    ExternalName = 'nco_cleared';

    fields
    {
        field(1; K; Guid) { ExternalName = 'nco_clearedid'; ExternalType = 'Uniqueidentifier'; }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    begin
        Clear(SystemId);
    end;
}

// Triggers that read a stored value of the row that is being written.
table 50931 "NCO Trigger Reads"
{
    TableType = CRM;

    fields
    {
        field(1; K; Guid) { }
        field(2; Kind; Option) { OptionMembers = None,Blob,BlobRef,Sum,Id; }
        field(3; Amount; Integer) { }
        field(4; Picture; Blob) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnModify()
    var
        Row: Record "NCO Trigger Reads";
        Ref: RecordRef;
    begin
        Row := Rec;
        Ref.GetTable(Row);
        case Kind of
            Kind::Blob:
                Row.CalcFields(Picture);
            Kind::BlobRef:
                Ref.Field(4).CalcField();
            Kind::Sum:
                Ref.Field(3).CalcSum();
            Kind::Id:
                if Ref.GetBySystemId(SystemId) then;
        end;
    end;
}
