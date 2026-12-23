// The two tables of another app that the neighbor app extends, and the code that copies a customer into a contact when the
// customer is inserted (the shape of a base application: Init and TransferFields in the OnInsert trigger of the source).
table 50530 "TRS Customer"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnInsert()
    var Update: Codeunit "TRS Contact Update";
    begin
        Update.InsertNewContact(Rec);
    end;

    trigger OnModify()
    var Update: Codeunit "TRS Contact Update";
    begin
        Update.ModifyContact(Rec);
    end;

    procedure CopyTo(var Cont: Record "TRS Contact")
    begin
        Cont.TransferFields(Rec);
    end;
}

table 50531 "TRS Contact"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50532 "TRS Contact Update"
{
    procedure InsertNewContact(var Cust: Record "TRS Customer")
    var Cont: Record "TRS Contact";
    begin
        Cont.Init();
        Cont.TransferFields(Cust);
        Cont.Insert(true);
    end;

    procedure CopyByValue(Cust: Record "TRS Customer"; var Cont: Record "TRS Contact")
    begin
        Cont.TransferFields(Cust);
    end;

    procedure ModifyContact(var Cust: Record "TRS Customer")
    var Cont: Record "TRS Contact";
    begin
        if Cont.Get(Cust."No.") then begin
            Cont.TransferFields(Cust);
            Cont.Modify(true);
        end;
    end;
}

// Four pairs of tables for the other pairs of the cells: a removed Code[20] into a live Code[5], a removed Date into a live
// Date, a removed Code[10] into a removed Code[10], a removed Code[10] into a Pending Code[20].
table 50533 "TRS Left A" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50534 "TRS Right A" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50535 "TRS Left B" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50536 "TRS Right B" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50537 "TRS Left C" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50538 "TRS Right C" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50539 "TRS Left D" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50540 "TRS Right D" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }

// Two enum pairs: a closed enum of this app, and (in the neighbor app) an extensible enum of another app.
enum 50541 "TRS Closed Kind"
{
    Extensible = false;
    value(0; One) { }
    value(1; Two) { }
}

table 50542 "TRS Left E" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50543 "TRS Right E" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50544 "TRS Left F" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50545 "TRS Right F" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }

// Own tables: the removed Code[20] field and the live Code[5] field of the same number are declared in this app.
table 50546 "TRS Own Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(50000; Tier; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
    keys { key(PK; "No.") { } }
}

table 50547 "TRS Own Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(50000; Tier; Code[5]) { }
    }
    keys { key(PK; "No.") { } }
}

// Pair G: a removed Code[10] field into a FlowField of the same number (a FlowField is no stored field).
table 50550 "TRS Left G" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50551 "TRS Right G" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }

// Pairs of further primary key shapes (the neighbor app adds the two fields): Text[30], two fields, a Code[30] key no probe
// ran, and a target whose key field has another number than the source's.
table 50552 "TRS Text Cust" { fields { field(1; "No."; Text[30]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50553 "TRS Text Cont" { fields { field(1; "No."; Text[30]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50554 "TRS Two Cust" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Line No.") { } } }
table 50555 "TRS Two Cont" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Line No.") { } } }
table 50556 "TRS Wide Cust" { fields { field(1; "No."; Code[30]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50557 "TRS Wide Cont" { fields { field(1; "No."; Code[30]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50558 "TRS Num Cont" { fields { field(3; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }

// Long keys and another order of the types (2629), and a long key with a field of a type no probe ran.
table 50559 "TRS Long Cust" { fields { field(1; "No."; Code[50]) { } field(3; "Name Part"; Text[30]) { } field(4; "Ref Id"; Guid) { } field(5; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Name Part", "Ref Id", "Line No.") { } } }
table 50560 "TRS Long Cont" { fields { field(1; "No."; Code[50]) { } field(3; "Name Part"; Text[30]) { } field(4; "Ref Id"; Guid) { } field(5; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Name Part", "Ref Id", "Line No.") { } } }
table 50561 "TRS Rev Cust" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "Line No.", "No.") { } } }
table 50562 "TRS Rev Cont" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; "Line No.", "No.") { } } }
table 50563 "TRS Big Cust" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(4; "Posting Date"; Date) { } field(5; "Big No."; BigInteger) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Line No.", "Posting Date", "Big No.") { } } }
table 50564 "TRS Big Cont" { fields { field(1; "No."; Code[20]) { } field(3; "Line No."; Integer) { } field(4; "Posting Date"; Date) { } field(5; "Big No."; BigInteger) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.", "Line No.", "Posting Date", "Big No.") { } } }
