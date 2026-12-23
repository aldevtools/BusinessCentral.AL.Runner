// The removed Code[10] field of the customer and the live Code[20] field of the contact, both of table extensions of this
// app on the two tables of the other app (the layout of corpus PR 2067, TransferFieldsRemovedText.al).
tableextension 50500 "TRS Cust Ext" extends "TRS Customer"
{
    fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50501 "TRS Cont Ext" extends "TRS Contact"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}

// Copies the customer into a contact in OnAfterInsert when bound.
codeunit 50511 "TRS Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"TRS Customer", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertCustomer(var Rec: Record "TRS Customer")
    var Cont: Record "TRS Contact";
    begin
        if Rec."No." <> 'S1' then
            exit;
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Rec);
        Cont."No." := 'S1X';
        Cont.Insert();
    end;
}

// The other pairs. A: removed Code[20] into live Code[5]. B: removed Date into live Date. C: removed Code[10] into removed
// Code[10]. D: removed Code[10] into a Pending Code[20].
tableextension 50502 "TRS Left A Ext" extends "TRS Left A"
{
    fields { field(50000; Tier; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50503 "TRS Right A Ext" extends "TRS Right A"
{
    fields { field(50000; Tier; Code[5]) { } }
}

tableextension 50504 "TRS Left B Ext" extends "TRS Left B"
{
    fields { field(50000; Flag; Date) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50505 "TRS Right B Ext" extends "TRS Right B"
{
    fields { field(50000; Flag; Date) { } }
}

tableextension 50506 "TRS Left C Ext" extends "TRS Left C"
{
    fields { field(50000; Gone; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50507 "TRS Right C Ext" extends "TRS Right C"
{
    fields { field(50000; Gone; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50508 "TRS Left D Ext" extends "TRS Left D"
{
    fields { field(50000; Pend; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50509 "TRS Right D Ext" extends "TRS Right D"
{
    fields { field(50000; Pend; Code[20]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

// E: a removed field of a closed enum of the tables' app into a live one. F: the same with an extensible enum of this app.
enum 50520 "TRS Other Kind"
{
    value(0; One) { }
    value(1; Two) { }
}

tableextension 50510 "TRS Left E Ext" extends "TRS Left E"
{
    fields { field(50000; Kind; Enum "TRS Closed Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50511 "TRS Right E Ext" extends "TRS Right E"
{
    fields { field(50000; Kind; Enum "TRS Closed Kind") { } }
}

tableextension 50512 "TRS Left F Ext" extends "TRS Left F"
{
    fields { field(50000; Kind; Enum "TRS Other Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50513 "TRS Right F Ext" extends "TRS Right F"
{
    fields { field(50000; Kind; Enum "TRS Other Kind") { } }
}

// Codeunits with a TableNo of the base tables: the Rec of a codeunit as the source and as the target of the copy (here, because
// they name the extension field).
codeunit 50513 "TRS Cust Runner"
{
    TableNo = "TRS Customer";

    trigger OnRun()
    var Cont: Record "TRS Contact";
    begin
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Rec);
        Cont.Insert(false);
    end;
}

codeunit 50514 "TRS Cont Runner"
{
    TableNo = "TRS Contact";

    trigger OnRun()
    var Cust: Record "TRS Customer";
    begin
        Cust."No." := 'C1';
        Cust.Name := 'Adam';
        Rec.TransferFields(Cust);
    end;
}

tableextension 50514 "TRS Left G Ext" extends "TRS Left G"
{
    fields { field(50000; Gone; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50515 "TRS Right G Ext" extends "TRS Right G"
{
    fields
    {
        field(50000; Gone; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("TRS Right G"."No." where("No." = field("No.")));
            Editable = false;
        }
    }
}

// What a page's Rec took from a customer, read back by the test.
codeunit 50517 "TRS Page Log"
{
    SingleInstance = true;

    procedure Set(NewText: Text)
    begin
        Logged := NewText;
    end;

    procedure Get(): Text
    begin
        exit(Logged);
    end;

    var
        Logged: Text;
}

// A card of the contact whose Rec is the target of the copy in OnAfterGetRecord.
page 50515 "TRS Contact Card"
{
    PageType = Card;
    SourceTable = "TRS Contact";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Prior; Rec."Prior No.") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Cust: Record "TRS Customer";
        Log: Codeunit "TRS Page Log";
    begin
        Cust.Get('C1');
        Rec.TransferFields(Cust);
        Log.Set(Rec."No." + '/' + Rec.Name + '/' + Rec."Prior No.");
    end;
}

// The same card with the copy in an action.
page 50516 "TRS Contact Action Card"
{
    PageType = Card;
    SourceTable = "TRS Contact";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Prior; Rec."Prior No.") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(TransferNow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Cust: Record "TRS Customer";
                    Log: Codeunit "TRS Page Log";
                begin
                    Cust.Get('C1');
                    Rec.TransferFields(Cust);
                    Log.Set(Rec."No." + '/' + Rec.Name + '/' + Rec."Prior No.");
                end;
            }
        }
    }
}

// The removed and the live field on the pairs of further primary key shapes.
tableextension 50516 "TRS Text Cust Ext" extends "TRS Text Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50517 "TRS Text Cont Ext" extends "TRS Text Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50518 "TRS Two Cust Ext" extends "TRS Two Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50519 "TRS Two Cont Ext" extends "TRS Two Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50520 "TRS Wide Cust Ext" extends "TRS Wide Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50521 "TRS Wide Cont Ext" extends "TRS Wide Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50522 "TRS Num Cont Ext" extends "TRS Num Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50523 "TRS Long Cust Ext" extends "TRS Long Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50524 "TRS Long Cont Ext" extends "TRS Long Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50525 "TRS Rev Cust Ext" extends "TRS Rev Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50526 "TRS Rev Cont Ext" extends "TRS Rev Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
tableextension 50527 "TRS Big Cust Ext" extends "TRS Big Cust" { fields { field(50000; "Group No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } }
tableextension 50528 "TRS Big Cont Ext" extends "TRS Big Cont" { fields { field(50000; "Prior No."; Code[20]) { } } }
