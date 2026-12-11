// The log of fix-10402-xrec-tableext, copied: each neighbor app compiles alone.
codeunit 70400 "NXT Log"
{
    SingleInstance = true;

    var
        Values: Dictionary of [Text, Text];

    procedure Reset()
    begin
        Clear(Values);
    end;

    procedure Note(Site: Text; Value: Text)
    begin
        if not Values.ContainsKey(Site) then
            Values.Add(Site, Value);
    end;

    procedure Get(Site: Text): Text
    var
        Value: Text;
    begin
        if Values.Get(Site, Value) then
            exit(Value);
        exit('<not noted>');
    end;
}

// Declares OnBeforeInsert, which writes nothing: G/L Budget Entry takes the measured insert path.
tableextension 70412 "NXT GLBE" extends "G/L Budget Entry"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeInsert()
    begin
    end;
}

// A Microsoft table whose extension's OnBeforeDelete validates: a Validate in a table extension's trigger of a DeleteAll(true)
// row on a table of Microsoft's apps.
tableextension 70415 "NXT Standard Text" extends "Standard Text"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeDelete()
    begin
        Validate(Description, 'TRIG');
    end;
}

// One extension each, a field only: the shape of runner issue 10402.
tableextension 70402 "NXT Sales Header" extends "Sales Header"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }
}

tableextension 70403 "NXT Purchase Header" extends "Purchase Header"
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }
}

// Declares OnBeforeInsert: the call takes the measured insert path on a Microsoft table outside the measured lists.
tableextension 70404 "NXT Job" extends Job
{
    fields
    {
        field(70400; "NXT Note"; Text[30]) { DataClassification = CustomerContent; }
    }

    trigger OnBeforeInsert()
    begin
        if Rec.Description = 'TOUCH' then
            Rec.SetFilter(Description, '<>%1', 'NONE');
        if Rec.Description = 'CHECK' then begin
            Rec.TestField(Description);
            Rec.Description := 'CHECKED';
        end;
    end;
}

codeunit 70406 "NXT Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterValidateEvent', 'Location Code', false, false)]
    local procedure SHLocationCode(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('SH.LOC', xRec."No.");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterValidateEvent', 'Incoming Document Entry No.', false, false)]
    local procedure SHIncomingDoc(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('SH.INC', xRec."Applies-to ID");
        Log.Note('SH.INCF', xRec.GetFilters());
    end;

    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnAfterValidateEvent', 'Sell-to Customer No.', false, false)]
    local procedure PHSellTo(var Rec: Record "Purchase Header"; var xRec: Record "Purchase Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('PH.SELL', xRec."No.");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnAfterValidateEvent', 'Incoming Document Entry No.', false, false)]
    local procedure PHIncomingDoc(var Rec: Record "Purchase Header"; var xRec: Record "Purchase Header")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('PH.INC', xRec."Applies-to ID");
    end;

    [EventSubscriber(ObjectType::Table, Database::Job, 'OnAfterValidateEvent', 'WIP Posting Method', false, false)]
    local procedure JobWipPostingMethod(var Rec: Record Job; var xRec: Record Job)
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('JOB.WPM', xRec."No.");
    end;

    // The body of the cell's subscriber (XRecOwnValidateObjects.al:624-627), under this app's names.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBELockTable(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTB') and (GLBudgetEntry.Description = 'CALLER') then
            GLBudgetEntry.LockTable();
    end;

    // The cell's body, in a subscriber that also subscribes to a second event.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnAfterShowDimensions', '', false, false)]
    local procedure GLBELockTableTwoEvents(var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTS') and (GLBudgetEntry.Description = 'CALLER') then
            GLBudgetEntry.LockTable();
    end;

    // A body that differs from the cell's in its text only: it writes Rec before LockTable and calls no procedure.
    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBEWritesThenLocks(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        if (GLBudgetEntry."Budget Name" = 'NXTW') and (GLBudgetEntry.Description = 'CALLER') then begin
            GLBudgetEntry.Description := 'SUBS';
            GLBudgetEntry.LockTable();
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnInsertOnAfterUpdateDimSets', '', false, false)]
    local procedure GLBEOtherActs(var TempDimensionSetEntry: Record "Dimension Set Entry" temporary; var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        case GLBudgetEntry."Budget Name" of
            'NXTF':
                if GLBudgetEntry.FieldNo(Description) = 0 then;
            'NXTP':
                LockBudgetEntry(GLBudgetEntry);
        end;
    end;

    local procedure LockBudgetEntry(var GLBudgetEntry: Record "G/L Budget Entry")
    begin
        GLBudgetEntry.LockTable();
    end;

    [EventSubscriber(ObjectType::Table, Database::"G/L Budget Entry", 'OnAfterValidateEvent', 'Dimension Set ID', false, false)]
    local procedure GLBEDimSetId(var Rec: Record "G/L Budget Entry"; var xRec: Record "G/L Budget Entry")
    var
        Log: Codeunit "NXT Log";
    begin
        if Rec."Budget Name" in ['NXTB', 'NXTF', 'NXTP', 'NXTS', 'NXTW'] then
            Log.Note('GLBE.DIM', xRec.Description + '|' + Format(xRec."User ID" = ''));
    end;

    [EventSubscriber(ObjectType::Table, Database::"Standard Text", 'OnAfterValidateEvent', 'Description', false, false)]
    local procedure STDescription(var Rec: Record "Standard Text"; var xRec: Record "Standard Text")
    var
        Log: Codeunit "NXT Log";
    begin
        Log.Note('ST.DESC', xRec.Description + '/' + xRec.GetFilters());
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterInsertEvent', '', false, false)]
    local procedure SHAfterInsert(var Rec: Record "Sales Header"; RunTrigger: Boolean)
    begin
        if Rec."Your Reference" <> 'NXTSUB' then
            exit;
        Rec."Applies-to ID" := 'NXTSUB';
        Rec.Validate("Incoming Document Entry No.", 0);
    end;
}

// The act of the OnBeforeDeleteEvent subscribers of "NXT Subscribers" until a test sets it back to ''.
codeunit 70408 "NXT Sub Act"
{
    SingleInstance = true;

    var
        Act: Code[20];

    procedure SetAct(NewAct: Code[20])
    begin
        Act := NewAct;
    end;

    procedure Get(): Code[20]
    begin
        exit(Act);
    end;
}

// The OnBeforeDeleteEvent subscribers of the subscriber tests, bound by those tests only: a subscriber outside Microsoft's
// apps on Sales Header or Purchase Header changes what the other tests of these tables run.
codeunit 70409 "NXT Delete Subs"
{
    EventSubscriberInstance = Manual;

    // The SB cells on Sales Header (corpus PR 2010 at a4033236 XRecOwnValidateTests.al:2557-:2594): a subscriber of this
    // app acts on Rec before the own OnDelete of each DeleteAll(true) row, by the act a test sets ("NXT Sub Act"): ASSIGN
    // assigns Your Reference, VALIDATE validates it, READ reads Rec's No. only.
    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SHBeforeDelete(var Rec: Record "Sales Header"; RunTrigger: Boolean)
    var
        Act: Codeunit "NXT Sub Act";
        Log: Codeunit "NXT Log";
    begin
        case Act.Get() of
            'ASSIGN':
                Rec."Your Reference" := 'SUBS';
            'VALIDATE':
                Rec.Validate("Your Reference", 'SUBS');
            'READ':
                Log.Note('SH.S', Rec."No.");
        end;
    end;

    // The same assignment on Purchase Header, which no SB cell runs.
    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure PHBeforeDelete(var Rec: Record "Purchase Header"; RunTrigger: Boolean)
    var
        Act: Codeunit "NXT Sub Act";
    begin
        if Act.Get() = 'ASSIGN' then
            Rec."Your Reference" := 'SUBS';
    end;
}
