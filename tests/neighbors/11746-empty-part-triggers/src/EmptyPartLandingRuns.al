// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onnewrecord-page-trigger
// Scope: in-scope (Cloud-compatible)
// Neighbor app: the objects and tests of corpus codeunit "PG ELR Tests", the tests main refuses last, and shapes that stay as on main.
// Fixtures used: Probe Observer (codeunit 69160); own objects declared in this file (PG ELR *)
// local object: the page type, properties, link and triggers of the part and of its host are under test, and the tests commit their rows; the
//   SingleInstance log is owned by test codeunit 93919 only.
// Area (al-runner issue 11746): a part that shows no row. How often its OnNewRecord and OnAfterGetCurrRecord run, whether OnValidate of the link field runs,
//   what Rec and xRec hold, and which moves of the host read the part again. The PG NRP files pin what Rec holds; their logs drop repeated entries.
// Matrix: 53 hosts (page type, host and part properties, FactBoxes, link by field, const and filter, a link value the table relation does not find, a page
//   extension with a subscriber) crossed with OpenView and OpenEdit and the moves Next, Previous, First, Last, GoToKey, GoToRecord and a host filter.
//   Hosts opened by Page.Run and Page.RunModal, a filter set on the part, a part that stood on its second and last row.
// Facts, the host standing on a stored row:
//   - One run (OnNewRecord, OnAfterGetCurrRecord; the link value is not validated): host opened with OpenView, host or part page Editable = false, part in
//     area(FactBoxes). Also in OpenEdit when the table relation of the link field does not find the link value.
//   - Two runs, the link value validated before the first one: every other part without a line for a new row, a ListPart with InsertAllowed = false and a
//     CardPart alike. Editable = false on the part control and CurrPage.Editable := false in OnOpenPage of the part do not change it.
//   - The second run starts from a fresh record: it does not see what OnNewRecord wrote in the first one. After it, Rec keeps what OnNewRecord wrote.
//   - xRec: in OnValidate of the link field and in OnNewRecord the row the part stood on last (blank when none) in the first of two
//     runs, blank in the other forms; in OnAfterGetCurrRecord the line itself.
//   - A host move that keeps the link values (a link by const or filter, a field with the same value on both host rows, the host staying on its row)
//     reads nothing of the part, on each version (*_PartReadsNothing). When a row of the part's table was added or changed since the part was read, BC 27
//     and 28 still read nothing and the part shows the old values; from BC 29 on the first such move reads the part again, and the moves after it read
//     nothing (*_RowInserted_* and *_RowModified_*). After a deletion no trigger runs on any version; from BC 29 on the part is
//     blank (*_RowDeleted_*). A host filter that leaves no row makes the way back read the part on each version.
//   - SourceTableView, PopulateAllFields, AutoSplitKey, DelayedInsert, ModifyAllowed, DeleteAllowed and OnFindRecord of the part, InsertAllowed,
//     ModifyAllowed and row triggers of the host, and a second part change none of this.
//   - A part with SourceTableTemporary = true runs the same triggers the same number of times. Its xRec differs: OnAfterGetCurrRecord on the blank line
//     reads a blank one, each OnNewRecord the row that OnOpenPage of the part left on Rec, OnValidate the row the part stood on last.
//   - A filter on the part that leaves no row, a host opened by Page.Run or Page.RunModal (as OpenEdit) and a link of two or three terms follow the same rules.
//   - GoToKey reads the part at each host row it passes.
//   - An error in a trigger fails the open in the one-run form. In the two-run form the open goes on.
// Skipped: a ListPart with a line for a new row (its three runs are pinned elsewhere), a host on a new row or without a row, a Provider link, List hosts.
// BC versions: 27.5+

codeunit 85447 "PG ELR Log"
{
    SingleInstance = true;

    var
        Buf: Text;
        FailAt: Text;

    procedure Add(Entry: Text)
    begin
        if Buf <> '' then
            Buf += ';';
        Buf += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Buf;
        Buf := '';
    end;

    procedure Reset(NewFailAt: Text)
    begin
        Buf := '';
        FailAt := NewFailAt;
    end;

    procedure FailIf(Trig: Text)
    begin
        if Trig = FailAt then
            Error('stopped in %1', Trig);
    end;
}

table 85448 "PG ELR Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Other; Code[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 85449 "PG ELR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Host No."; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "PG ELR Log";
            begin
                Log.Add('val x=' + xRec."Host No." + '/' + Format(xRec.Line));
            end;
        }
        field(2; Line; Integer) { }
        field(3; Txt; Text[30]) { }
    }

    keys
    {
        key(PK; "Host No.", Line) { Clustered = true; }
    }
}

table 85450 "PG ELR Rel Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Host No."; Code[20])
        {
            TableRelation = "PG ELR Host";
            trigger OnValidate()
            var
                Log: Codeunit "PG ELR Log";
            begin
                Log.Add('val x=' + xRec."Host No." + '/' + Format(xRec.Line));
            end;
        }
        field(2; Line; Integer) { }
        field(3; Txt; Text[30]) { }
    }

    keys
    {
        key(PK; "Host No.", Line) { Clustered = true; }
    }
}

page 85451 "PG ELR List"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85452 "PG ELR List RO"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85453 "PG ELR List Off"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnOpenPage()
    begin
        CurrPage.Editable := false;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85454 "PG ELR List Write"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        if Rec.Txt <> '' then
            Log.Add('kept');
        Rec.Txt := 'new';
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85455 "PG ELR List Rel"
{
    PageType = ListPart;
    SourceTable = "PG ELR Rel Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85456 "PG ELR List Ext"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85457 "PG ELR Card"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85458 "PG ELR Card RO"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 85459 "PG ELR Card Rel"
{
    PageType = CardPart;
    SourceTable = "PG ELR Rel Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

pageextension 85460 "PG ELR List Ext Ext" extends "PG ELR List Ext"
{
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        ExtLog.Add('ext NEW');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        ExtLog.Add('ext AGCR');
    end;

    var
        ExtLog: Codeunit "PG ELR Log";
}

codeunit 85461 "PG ELR Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"PG ELR List Ext", OnNewRecordEvent, '', false, false)]
    local procedure OnNewRecord(var Rec: Record "PG ELR Row")
    var
        Log: Codeunit "PG ELR Log";
    begin
        Log.Add('sub NEW=' + Rec."Host No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"PG ELR List Ext", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure OnAfterGetCurrRecord(var Rec: Record "PG ELR Row")
    var
        Log: Codeunit "PG ELR Log";
    begin
        Log.Add('sub AGCR=' + Rec."Host No.");
    end;
}

page 85462 "PG ELR H List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85463 "PG ELR H Card"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85464 "PG ELR H Doc List"
{
    PageType = Document;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85465 "PG ELR H Doc Card"
{
    PageType = Document;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85466 "PG ELR H List RO"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List RO")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85467 "PG ELR H Card RO"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card RO")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85468 "PG ELR H List Off"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Off")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85469 "PG ELR H List Ctl RO"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                Editable = false;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85470 "PG ELR H Fact List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            }
        area(FactBoxes)
        {
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85471 "PG ELR H Fact Card"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            }
        area(FactBoxes)
        {
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85472 "PG ELR H Host RO"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85473 "PG ELR H Host NoIns"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85474 "PG ELR H Rel List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Rel")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('ZZ');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85475 "PG ELR H Rel Card"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card Rel")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field(Other);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85476 "PG ELR H Write"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Write")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85477 "PG ELR H Ext"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Ext")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85478 "PG ELR H ListPlus"
{
    PageType = ListPlus;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 85479 "PG ELR H Worksheet"
{
    PageType = Worksheet;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88748 "PG ELR H Unlinked"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88749 "PG ELR H Const List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H1');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88750 "PG ELR H Const Card"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H1');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88751 "PG ELR H Doc Const"
{
    PageType = Document;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H1');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88752 "PG ELR H Filter List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = filter('H1|H9');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88753 "PG ELR H Const Row"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H3');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88754 "PG ELR H Same List"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field(Other);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 88755 "PG ELR H Same Card"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field(Other);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93920 "PG ELR List Temp"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93921 "PG ELR H List Temp"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Temp")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93922 "PG ELR List View"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = where(Txt = filter('<>zz'));
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93923 "PG ELR H List View"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List View")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93924 "PG ELR List Pop"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    PopulateAllFields = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93925 "PG ELR H List Pop"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Pop")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93926 "PG ELR List Auto"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93927 "PG ELR H List Auto"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Auto")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93928 "PG ELR List Delay"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93929 "PG ELR H List Delay"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Delay")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93930 "PG ELR List NoMod"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;
    DeleteAllowed = false;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93931 "PG ELR H List NoMod"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List NoMod")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93932 "PG ELR List Find"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('find' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93933 "PG ELR H List Find"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Find")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93934 "PG ELR Card Temp"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93935 "PG ELR H Card Temp"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card Temp")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93936 "PG ELR Card NoIns"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93937 "PG ELR H Card NoIns"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card NoIns")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93938 "PG ELR Card Find"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('find' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93939 "PG ELR H Card Find"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card Find")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93940 "PG ELR List TempRow"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnOpenPage()
    begin
        Rec."Host No." := 'H3';
        Rec.Line := 1;
        Rec.Txt := 't';
        Rec.Insert();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93941 "PG ELR H List TempRow"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List TempRow")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93942 "PG ELR Card TempRow"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnOpenPage()
    begin
        Rec."Host No." := 'H3';
        Rec.Line := 1;
        Rec.Txt := 't';
        Rec.Insert();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93943 "PG ELR H Card TempRow"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card TempRow")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93944 "PG ELR H Host NoInsertOnly"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93945 "PG ELR H Host NoMod"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93946 "PG ELR H Host Trig"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        HostLog.Add('host AGR');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HostLog.Add('host AGCR');
    end;

    var
        HostLog: Codeunit "PG ELR Log";
}

page 93947 "PG ELR H Two Parts"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Q; "PG ELR Card")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93948 "PG ELR List TempRows"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnOpenPage()
    begin
        Rec."Host No." := 'H3';
        Rec.Line := 1;
        Rec.Txt := 't';
        Rec.Insert();
        Rec."Host No." := 'H2';
        Rec.Line := 2;
        Rec.Insert();
        Rec."Host No." := 'H4';
        Rec.Line := 3;
        Rec.Insert();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93949 "PG ELR H List TempRows"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List TempRows")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93955 "PG ELR Card TempRows"
{
    PageType = CardPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act=' + Snap());
                end;
            }
        }
    }

    var
        Log: Codeunit "PG ELR Log";

    trigger OnOpenPage()
    begin
        Rec."Host No." := 'H3';
        Rec.Line := 1;
        Rec.Txt := 't';
        Rec.Insert();
        Rec."Host No." := 'H2';
        Rec.Line := 2;
        Rec.Insert();
        Rec."Host No." := 'H4';
        Rec.Line := 3;
        Rec.Insert();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('NEW=' + SnapWithxRec());
        Log.FailIf('NEW');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR=' + SnapWithxRec());
        Log.FailIf('AGCR');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Host No." + '/' + Format(Rec.Line) + '/' + Rec.Txt);
    end;

    local procedure SnapWithxRec(): Text
    begin
        exit(Snap() + ',x=' + xRec."Host No." + '/' + Format(xRec.Line));
    end;
}

page 93956 "PG ELR H Card TempRows"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Card TempRows")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93957 "PG ELR H Const TempRow"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List TempRow")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H3');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93958 "PG ELR H Const Temp"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Temp")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = const('H1');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93959 "PG ELR H Same Temp"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List Temp")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field(Other);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93960 "PG ELR H Two Links"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No."), Line = const(7);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93961 "PG ELR H Text Link"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field(Other), Txt = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93962 "PG ELR H Three Links"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No."), Line = const(7), Txt = const('k');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93963 "PG ELR H Host Off"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable := false;
    end;
}

page 93964 "PG ELR H Host Temp"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Rec."No." := CopyStr('H' + Format(i), 1, MaxStrLen(Rec."No."));
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;
}

page 93965 "PG ELR H Hidden"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                Visible = false;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "PG ELR Log";
                begin
                    Log.Add('part=' + CurrPage.P.Page.Snap());
                end;
            }
            action(Upd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 93900 "PG ELR N List Host"
{
    PageType = List;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

page 93901 "PG ELR N New Line"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List New")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

page 93902 "PG ELR N Quiet"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Quiet")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

page 93903 "PG ELR N Provider"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR List")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(Q; "PG ELR List")
            {
                ApplicationArea = All;
                Provider = P;
                SubPageLink = "Host No." = field("Host No.");
            }
        }
    }
}

page 93904 "PG ELR List New"
{
    PageType = ListPart;
    SourceTable = "PG ELR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "PG ELR Log";
    begin
        Log.Add('NEW=' + Rec."Host No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "PG ELR Log";
    begin
        Log.Add('AGCR=' + Rec."Host No.");
    end;
}

page 93905 "PG ELR Quiet"
{
    PageType = CardPart;
    SourceTable = "PG ELR Quiet Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }
}

table 93906 "PG ELR Quiet Row"
{
    fields
    {
        field(1; "Host No."; Code[20]) { }
        field(2; Line; Integer) { }
        field(3; Txt; Text[30]) { }
    }

    keys
    {
        key(PK; "Host No.", Line) { Clustered = true; }
    }
}

page 93908 "PG ELR N Caption"
{
    PageType = Card;
    SourceTable = "PG ELR Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "PG ELR Caption")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }
}

// No trigger: only the function behind the caption tells how often the page evaluates its expressions.
page 93909 "PG ELR Caption"
{
    PageType = CardPart;
    SourceTable = "PG ELR Quiet Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; CaptionClass = CaptionOf(); }
            }
        }
    }

    local procedure CaptionOf(): Text
    var
        Log: Codeunit "PG ELR Log";
    begin
        Log.Add('cap');
        exit('3,Text');
    end;
}

codeunit 93917 "PG ELR Tests A"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PG ELR Log";
        ModalLog: List of [Text];

    // Hosts H1, H2 and H3; one part row, of H3. Committed: a failed open rolls back.
    local procedure Initialize(FailAt: Text)
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        RelRow: Record "PG ELR Rel Row";
        i: Integer;
    begin
        HostRow.DeleteAll();
        Row.DeleteAll();
        RelRow.DeleteAll();
        for i := 1 to 3 do begin
            HostRow."No." := CopyStr('H' + Format(i), 1, MaxStrLen(HostRow."No."));
            HostRow.Other := 'NONE';
            HostRow.Insert();
        end;
        Row."Host No." := 'H3';
        Row.Line := 1;
        Row.Txt := 'c';
        Row.Insert();
        Commit();
        Log.Reset(FailAt);
    end;

    [Test]
    procedure List_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure DocCard_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure DocCard_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListRO_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List RO";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListRO_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List RO";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardRO_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card RO";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardRO_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card RO";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListOff_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Off";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListOff_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Off";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListCtlRO_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Ctl RO";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListCtlRO_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Ctl RO";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure FactList_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure FactList_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure FactCard_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure FactCard_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostRO_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host RO";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostRO_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host RO";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoIns_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoIns";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoIns_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoIns";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure Write_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Write";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/new,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/new,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Write_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Write";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/new,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/new,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/new,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/new,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/new,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Ext_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Ext";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0;ext AGCR;sub AGCR=H3');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1;ext AGCR;sub AGCR=H3');
        Observer.Verify();
    end;

    [Test]
    procedure Ext_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Ext";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1;NEW=H1/0/,x=/0;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2;NEW=H2/0/,x=/0;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0;ext AGCR;sub AGCR=H3');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2;NEW=H2/0/,x=/0;ext NEW;sub NEW=H2;AGCR=H2/0/,x=H2/0;ext AGCR;sub AGCR=H2');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1;NEW=H1/0/,x=/0;ext NEW;sub NEW=H1;AGCR=H1/0/,x=H1/0;ext AGCR;sub AGCR=H1');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1;ext AGCR;sub AGCR=H3');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H ListPlus";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H ListPlus";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Worksheet";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Worksheet";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Unlinked_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Unlinked";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure Unlinked_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Unlinked";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_RowInserted_HostStaysOnRow_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', 'late');
        Observer.Expect('value after move', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_HostFilterKeepsRow_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Host.Filter.SetFilter("No.", 'H2|H3');
        Observer.Observe('filter H2|H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('filter H2|H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_GoToKeyPastRow_PartReadsPassedRow()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.GoToKey('H3');
        Observer.Observe('go to H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('go to H3', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('go to H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_PartAction_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.P.PartAct.Invoke();
        Observer.Observe('part action', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part action', 'act=H1/0/;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_HostUpdate_PartLandsAgain()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Upd.Invoke();
        Observer.Observe('host update', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host update', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenView_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenEdit_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenView_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenEdit_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenView_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenEdit_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenView_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenEdit_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0;NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('back on H1', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=/0');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenView_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Txt := 'late';
        Row.Modify();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('back on H1', 'AGR=H3/1/late;AGR=H3/1/late;AGCR=H3/1/late,x=H3/1');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenEdit_HostWithoutRowBetween_PartReadsAgain()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Txt := 'late';
        Row.Modify();
        Host.Filter.SetFilter("No.", 'X');
        Log.Take();
        Host.Filter.SetFilter("No.", '');
        Observer.Observe('back on H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('back on H1', 'AGR=H3/1/late;AGR=H3/1/late;AGCR=H3/1/late,x=H3/1');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenView_RowInserted_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenView_RowModified_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row.Txt := 'later';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/later;AGCR=NONE/0/later,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'later');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenEdit_RowInserted_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenEdit_RowModified_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row.Txt := 'later';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/later;AGCR=NONE/0/later,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'later');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenView_RowInserted_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenView_RowModified_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row.Txt := 'later';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/later;AGCR=NONE/0/later,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'later');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenEdit_RowInserted_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenEdit_RowModified_HostMovesKeepLinkValue_PartReadsItFromBC29()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row.Txt := 'later';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', 'AGR=NONE/0/later;AGCR=NONE/0/later,x=NONE/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'later');
        Observer.Verify();
    end;

    [Test]
    procedure Write_OpenView_HostActionReadsPartRec_KeepsOnNewRecordValue()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Write";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.ReadPart.Invoke();
        Observer.Observe('part rec', Log.Take().Split(';').Get(1));
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('part rec', 'part=H1/0/new');
        Observer.Verify();
    end;

    [Test]
    procedure Write_OpenEdit_HostActionReadsPartRec_KeepsOnNewRecordValue()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Write";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.ReadPart.Invoke();
        Observer.Observe('part rec', Log.Take().Split(';').Get(1));
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/new,x=H1/0');
        Observer.Expect('part rec', 'part=H1/0/new');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_HostActionReadsPartRec_KeepsOnNewRecordValue()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.ReadPart.Invoke();
        Observer.Observe('part rec', Log.Take().Split(';').Get(1));
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part rec', 'part=H1/0/');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_HostActionReadsPartRec_KeepsOnNewRecordValue()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.ReadPart.Invoke();
        Observer.Observe('part rec', Log.Take().Split(';').Get(1));
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('part rec', 'part=H1/0/');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_ErrorInOnNewRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('NEW');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in NEW');
        Observer.Expect('log', 'NEW=H1/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_ErrorInOnAfterGetCurrRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('AGCR');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in AGCR');
        Observer.Expect('log', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_ErrorInOnNewRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('NEW');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in NEW');
        Observer.Expect('log', 'NEW=H1/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_ErrorInOnAfterGetCurrRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('AGCR');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in AGCR');
        Observer.Expect('log', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure CardRO_OpenEdit_ErrorInOnNewRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card RO";
    begin
        Initialize('NEW');
        asserterror Host.OpenEdit();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in NEW');
        Observer.Expect('log', 'NEW=H1/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure CardRO_OpenEdit_ErrorInOnAfterGetCurrRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card RO";
    begin
        Initialize('AGCR');
        asserterror Host.OpenEdit();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in AGCR');
        Observer.Expect('log', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure FactList_OpenEdit_ErrorInOnNewRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact List";
    begin
        Initialize('NEW');
        asserterror Host.OpenEdit();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in NEW');
        Observer.Expect('log', 'NEW=H1/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure FactList_OpenEdit_ErrorInOnAfterGetCurrRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Fact List";
    begin
        Initialize('AGCR');
        asserterror Host.OpenEdit();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in AGCR');
        Observer.Expect('log', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenView_ErrorInOnNewRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('NEW');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in NEW');
        Observer.Expect('log', 'NEW=NONE/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenView_ErrorInOnAfterGetCurrRecord_OpenFails()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('AGCR');
        asserterror Host.OpenView();
        Observer.Observe('open', GetLastErrorText());
        Observer.Observe('log', Log.Take());
        Observer.Expect('open', 'stopped in AGCR');
        Observer.Expect('log', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_ErrorInOnNewRecord_ErrorCode()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('NEW');
        asserterror Host.OpenView();
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('code', 'Dialog:TargetInvocation');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenView_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocList_OpenEdit_HostStaysOnRow_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.First();
        Observer.Observe('first', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to key', Log.Take());
        HostRow.Get('H1');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record', Log.Take());
        Host.First();
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Host.Next();
        Host.Previous();
        Log.Take();
        Observer.Observe('value after move', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('first', '');
        Observer.Expect('go to key', '');
        Observer.Expect('go to record', '');
        Observer.Expect('value', '');
        Observer.Expect('value after move', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenView_NoRow_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenView_Row_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenEdit_NoRow_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameList_OpenEdit_Row_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same List";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenView_NoRow_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenView_Row_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenEdit_NoRow_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameCard_OpenEdit_Row_HostMovesKeepLinkValue_PartReadsNothing()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Card";
    begin
        Initialize('');
        Row."Host No." := 'NONE';
        Row.Txt := 'late';
        Row.Insert();
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=NONE/0/late;AGCR=NONE/0/late,x=NONE/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ListTemp_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Temp";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure ListTemp_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Temp";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'val x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Expect('previous H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'val x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure ListView_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List View";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListView_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List View";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListPop_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Pop";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListPop_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Pop";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListAuto_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Auto";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListAuto_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Auto";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListDelay_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Delay";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListDelay_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Delay";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListNoMod_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List NoMod";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListNoMod_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List NoMod";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListFind_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Find";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'find=><;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'find=><;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'find=><;AGR=H3/1/c;find=;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'find=><;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'find=><;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'find=><;AGR=H3/1/c;find=;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListFind_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List Find";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'find=><;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'find=><;val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'find=><;AGR=H3/1/c;find=;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'find=><;val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'find=><;val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'find=><;AGR=H3/1/c;find=;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardTemp_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card Temp";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure CardTemp_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card Temp";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'val x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Expect('previous H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'val x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=/0');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoIns_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card NoIns";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoIns_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card NoIns";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardFind_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card Find";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'find=><;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'find-;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'find-;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'find-;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'find-;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'find-;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardFind_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card Find";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'find=><;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'find-;val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'find-;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'find-;val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'find-;val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'find-;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListTempRow_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List TempRow";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListTempRow_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List TempRow";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardTempRow_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card TempRow";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure CardTempRow_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card TempRow";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoInsertOnly_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoInsertOnly";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoInsertOnly_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoInsertOnly";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoMod_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoMod";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostNoMod_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host NoMod";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostTrig_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Trig";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'host AGR;host AGCR;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'host AGR;host AGCR;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'host AGR;host AGCR;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'host AGR;host AGCR;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'host AGR;host AGCR;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'host AGR;host AGCR;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostTrig_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Trig";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'host AGR;host AGCR;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'host AGR;host AGCR;val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'host AGR;host AGCR;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'host AGR;host AGCR;val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'host AGR;host AGCR;val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'host AGR;host AGCR;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure TwoParts_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Two Parts";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure TwoParts_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Two Parts";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure ListTempRows_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List TempRows";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H2/2/t;AGR=H2/2/t;AGCR=H2/2/t,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Expect('previous H2', 'AGR=H2/2/t;AGR=H2/2/t;AGCR=H2/2/t,x=H3/1');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Verify();
    end;

    [Test]
    procedure ListTempRows_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List TempRows";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H2/2/t;AGR=H2/2/t;AGCR=H2/2/t,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Expect('previous H2', 'AGR=H2/2/t;AGR=H2/2/t;AGCR=H2/2/t,x=H3/1');
        Observer.Expect('first H1', 'val x=H2/2;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Verify();
    end;

    [Test]
    procedure CardTempRows_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card TempRows";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H2/2/t;AGCR=H2/2/t,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Expect('previous H2', 'AGR=H2/2/t;AGCR=H2/2/t,x=H3/1');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Verify();
    end;

    [Test]
    procedure CardTempRows_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card TempRows";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H2/2/t;AGCR=H2/2/t,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Expect('previous H2', 'AGR=H2/2/t;AGCR=H2/2/t,x=H3/1');
        Observer.Expect('first H1', 'val x=H2/2;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0;NEW=H1/0/,x=H4/3;AGCR=H1/0/,x=/0');
        Observer.Expect('last H3', 'AGR=H3/1/t;AGCR=H3/1/t,x=H2/2');
        Observer.Verify();
    end;

    [Test]
    procedure SameTemp_OpenView_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Temp";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure SameTemp_OpenEdit_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Same Temp";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Two Links";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('next H2', 'NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('next H3', 'NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Expect('previous H2', 'NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('first H1', 'NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('last H3', 'NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Two Links";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('next H3', 'val x=/0;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Expect('previous H2', 'val x=/0;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('first H1', 'val x=/0;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('last H3', 'val x=/0;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Verify();
    end;

    [Test]
    procedure TextLink_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Text Link";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H3', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('previous H2', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('first H1', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('last H3', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Verify();
    end;

    [Test]
    procedure TextLink_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Text Link";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H2', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('next H3', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('previous H2', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('first H1', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('last H3', 'val x=/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0;NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Verify();
    end;

    [Test]
    procedure ThreeLinks_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Three Links";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('next H2', 'NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('next H3', 'NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Expect('previous H2', 'NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('first H1', 'NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('last H3', 'NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Verify();
    end;

    [Test]
    procedure ThreeLinks_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Three Links";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('next H3', 'val x=/0;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Expect('previous H2', 'val x=/0;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7;NEW=H2/7/,x=/0;AGCR=H2/7/,x=H2/7');
        Observer.Expect('first H1', 'val x=/0;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7;NEW=H1/7/,x=/0;AGCR=H1/7/,x=H1/7');
        Observer.Expect('last H3', 'val x=/0;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7;NEW=H3/7/,x=/0;AGCR=H3/7/,x=H3/7');
        Observer.Verify();
    end;

    [Test]
    procedure HostOff_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Off";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostOff_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Off";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostTemp_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Temp";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure HostTemp_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Host Temp";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('last H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Hidden_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Hidden";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure Hidden_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Hidden";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_FilterOnPartLeavesNoRow_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenView();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Filter.SetFilter(Txt, 'zz');
        Observer.Observe('filter', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Filter.SetFilter(Txt, '');
        Observer.Observe('no filter', Log.Take());
        Observer.Expect('filter', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('no filter', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_FilterOnPartLeavesNoRow_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.OpenEdit();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Filter.SetFilter(Txt, 'zz');
        Observer.Observe('filter', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Filter.SetFilter(Txt, '');
        Observer.Observe('no filter', Log.Take());
        Observer.Expect('filter', 'val x=H3/1;NEW=H3/0/,x=H3/1;AGCR=H3/0/,x=H3/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'val x=H3/1;NEW=H3/0/,x=H3/1;AGCR=H3/0/,x=H3/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('no filter', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_PartStoodOnSecondRow_PartTriggerRuns()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Row."Host No." := 'H3';
        Row.Line := 2;
        Row.Insert();
        Row.Line := 3;
        Row.Insert();
        Host.OpenView();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Next();
        Observer.Observe('part next', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Last();
        Observer.Observe('part last', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('part next', 'AGR=H3/2/;AGR=H3/2/;AGCR=H3/2/,x=H3/1');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/2/;AGR=H3/3/;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/2');
        Observer.Expect('part last', 'AGR=H3/3/;AGR=H3/3/;AGCR=H3/3/,x=H3/1');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_PartStoodOnSecondRow_PartTriggerRuns()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Row."Host No." := 'H3';
        Row.Line := 2;
        Row.Insert();
        Row.Line := 3;
        Row.Insert();
        Host.OpenEdit();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Next();
        Observer.Observe('part next', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Last();
        Observer.Observe('part last', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('part next', 'AGR=H3/2/;AGR=H3/2/;AGCR=H3/2/,x=H3/1');
        Observer.Expect('previous H2', 'val x=H3/2;NEW=H2/0/,x=H3/2;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/2/;AGR=H3/3/;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/2');
        Observer.Expect('part last', 'AGR=H3/3/;AGR=H3/3/;AGCR=H3/3/,x=H3/1');
        Observer.Expect('first H1', 'val x=H3/3;NEW=H1/0/,x=H3/3;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure List_PageRunTrapped_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('');
        Host.Trap();
        Page.Run(Page::"PG ELR H List");
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHostHandler')]
    procedure List_PageRunModal_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize('');
        Clear(ModalLog);
        Page.RunModal(Page::"PG ELR H List");
        Observer.Observe('open', ModalLog.Get(1));
        Observer.Observe('next H2', ModalLog.Get(2));
        Observer.Observe('next H3', ModalLog.Get(3));
        Observer.Observe('previous H2', ModalLog.Get(4));
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure ListHostHandler(var Host: TestPage "PG ELR H List")
    begin
        ModalLog.Add(Log.Take());
        Host.Next();
        ModalLog.Add(Log.Take());
        Host.Next();
        ModalLog.Add(Log.Take());
        Host.Previous();
        ModalLog.Add(Log.Take());
    end;

    [Test]
    procedure Card_OpenView_FilterOnPartLeavesNoRow_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenView();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Filter.SetFilter(Txt, 'zz');
        Observer.Observe('filter', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Filter.SetFilter(Txt, '');
        Observer.Observe('no filter', Log.Take());
        Observer.Expect('filter', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('no filter', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_FilterOnPartLeavesNoRow_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Filter.SetFilter(Txt, 'zz');
        Observer.Observe('filter', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Filter.SetFilter(Txt, '');
        Observer.Observe('no filter', Log.Take());
        Observer.Expect('filter', 'val x=H3/1;NEW=H3/0/,x=H3/1;AGCR=H3/0/,x=H3/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'val x=H3/1;NEW=H3/0/,x=H3/1;AGCR=H3/0/,x=H3/0;NEW=H3/0/,x=/0;AGCR=H3/0/,x=H3/0');
        Observer.Expect('no filter', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_PartStoodOnSecondRow_PartTriggerRuns()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Row."Host No." := 'H3';
        Row.Line := 2;
        Row.Insert();
        Row.Line := 3;
        Row.Insert();
        Host.OpenView();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Next();
        Observer.Observe('part next', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Last();
        Observer.Observe('part last', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('part next', 'AGR=H3/2/;AGCR=H3/2/,x=H3/1');
        Observer.Expect('previous H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/2');
        Observer.Expect('part last', '');
        Observer.Expect('first H1', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_PartStoodOnSecondRow_PartTriggerRuns()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Row."Host No." := 'H3';
        Row.Line := 2;
        Row.Insert();
        Row.Line := 3;
        Row.Insert();
        Host.OpenEdit();
        Host.GoToKey('H3');
        Log.Take();
        Host.P.Next();
        Observer.Observe('part next', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.P.Last();
        Observer.Observe('part last', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('part next', 'AGR=H3/2/;AGCR=H3/2/,x=H3/1');
        Observer.Expect('previous H2', 'val x=H3/2;NEW=H2/0/,x=H3/2;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/2');
        Observer.Expect('part last', '');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Verify();
    end;

    [Test]
    procedure Card_PageRunTrapped_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.Trap();
        Page.Run(Page::"PG ELR H Card");
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHostHandler')]
    procedure Card_PageRunModal_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize('');
        Clear(ModalLog);
        Page.RunModal(Page::"PG ELR H Card");
        Observer.Observe('open', ModalLog.Get(1));
        Observer.Observe('next H2', ModalLog.Get(2));
        Observer.Observe('next H3', ModalLog.Get(3));
        Observer.Observe('previous H2', ModalLog.Get(4));
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'val x=/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('previous H2', 'val x=H3/1;NEW=H2/0/,x=H3/1;AGCR=H2/0/,x=H2/0;NEW=H2/0/,x=/0;AGCR=H2/0/,x=H2/0');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure CardHostHandler(var Host: TestPage "PG ELR H Card")
    begin
        ModalLog.Add(Log.Take());
        Host.Next();
        ModalLog.Add(Log.Take());
        Host.Next();
        ModalLog.Add(Log.Take());
        Host.Previous();
        ModalLog.Add(Log.Take());
    end;
}

codeunit 93918 "PG ELR Tests N"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PG ELR Log";
        ModalLog: List of [Text];

    // Hosts H1, H2 and H3; one part row, of H3. Committed: a failed open rolls back.
    local procedure Initialize(FailAt: Text)
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        RelRow: Record "PG ELR Rel Row";
        i: Integer;
    begin
        HostRow.DeleteAll();
        Row.DeleteAll();
        RelRow.DeleteAll();
        for i := 1 to 3 do begin
            HostRow."No." := CopyStr('H' + Format(i), 1, MaxStrLen(HostRow."No."));
            HostRow.Other := 'NONE';
            HostRow.Insert();
        end;
        Row."Host No." := 'H3';
        Row.Line := 1;
        Row.Txt := 'c';
        Row.Insert();
        Commit();
        Log.Reset(FailAt);
    end;

    [Test]
    procedure ListHost_OpenView_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N List Host";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure NewLine_OpenView_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N New Line";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', 'NEW=H1;AGCR=H1');
        Observer.Expect('next H2', 'NEW=H2;AGCR=H2');
        Observer.Expect('next H3', 'AGCR=H3');
        Observer.Expect('first H1', 'NEW=H1;AGCR=H1');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_OpenView_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Provider";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('next H2', 'NEW=H2/0/,x=/0;AGCR=H2/0/,x=/0');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=/0');
        Observer.Expect('first H1', 'NEW=H1/0/,x=H3/1;AGCR=H1/0/,x=H3/1;NEW=/0/,x=H3/1;AGCR=/0/,x=H3/1');
        Observer.Verify();
    end;

    [Test]
    procedure Quiet_OpenView_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Quiet";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('first H1', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ListHost_OpenEdit_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N List Host";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('first H1', '');
        Observer.Verify();
    end;

    [Test]
    procedure NewLine_OpenEdit_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N New Line";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1;AGCR=H1;NEW=H1;AGCR=H1;val x=/0;NEW=H1;AGCR=H1');
        Observer.Expect('next H2', 'val x=/0;NEW=H2;AGCR=H2;NEW=H2;AGCR=H2;val x=/0;NEW=H2;AGCR=H2');
        Observer.Expect('next H3', 'AGCR=H3');
        Observer.Expect('first H1', 'val x=H3/1;NEW=H1;AGCR=H1;NEW=H1;AGCR=H1;val x=H3/1;NEW=H1;AGCR=H1');
        Observer.Verify();
    end;

    [Test]
    procedure Provider_OpenEdit_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Provider";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0;AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('first H1', '');
        Observer.Verify();
    end;

    [Test]
    procedure Quiet_OpenEdit_Navigation()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Quiet";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', '');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('first H1', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure HostNew_NewAfterOpen()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Host.New();
        Log.Take();
        Host.NoCtl.SetValue('H9');
        Observer.Observe('key', Log.Take());
        Observer.Expect('key', '');
        Observer.Verify();
    end;

    [Test]
    procedure HostNew_OpenNew()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('');
        Host.OpenNew();
        Observer.Observe('open', Log.Take());
        Observer.Finish();
    end;

    [Test]
    procedure ConstRow_TypedThenHostNext()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenEdit();
        Host.P.TxtCtl.SetValue('typed');
        Host.Next();
        Observer.Observe('next', Log.Take());
        Observer.Finish();
    end;

    [Test]
    procedure Caption_OpenView_Evaluations()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Caption";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Observer.Expect('open', 'cap');
        Observer.Expect('next H2', 'cap');
        Observer.Verify();
    end;

    [Test]
    procedure Caption_OpenEdit_Evaluations()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR N Caption";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Observer.Expect('open', 'cap');
        Observer.Expect('next H2', 'cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRO_OpenEdit_ErrorInOnNewRecord_ErrorCode()
    var
        Host: TestPage "PG ELR H Card RO";
    begin
        Initialize('NEW');
        asserterror Host.OpenEdit();
        Error('code %1', GetLastErrorCode());
    end;
}

codeunit 93919 "PG ELR Tests R"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PG ELR Log";
        ModalLog: List of [Text];

    // Hosts H1, H2 and H3; one part row, of H3. Committed: a failed open rolls back.
    local procedure Initialize(FailAt: Text)
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        RelRow: Record "PG ELR Rel Row";
        i: Integer;
    begin
        HostRow.DeleteAll();
        Row.DeleteAll();
        RelRow.DeleteAll();
        for i := 1 to 3 do begin
            HostRow."No." := CopyStr('H' + Format(i), 1, MaxStrLen(HostRow."No."));
            HostRow.Other := 'NONE';
            HostRow.Insert();
        end;
        Row."Host No." := 'H3';
        Row.Line := 1;
        Row.Txt := 'c';
        Row.Insert();
        Commit();
        Log.Reset(FailAt);
    end;

    [Test]
    procedure RelList_OpenView_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=ZZ/0/,x=/0;AGCR=ZZ/0/,x=ZZ/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure RelList_OpenEdit_HostNavigation_PartTriggerRuns()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=ZZ/0/,x=/0;AGCR=ZZ/0/,x=ZZ/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenView_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenEdit_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenView_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenEdit_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenView_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenEdit_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenView_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenEdit_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0;NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenView_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'c');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenEdit_HostMoves_PartReadsNothing()
    var
        HostRow: Record "PG ELR Host";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'c');
        Observer.Verify();
    end;

    [Test]
    procedure ConstTemp_OpenView_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Temp";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstTemp_OpenEdit_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Temp";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenView_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstList_OpenEdit_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0;AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenView_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstCard_OpenEdit_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenView_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure DocConst_OpenEdit_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Doc Const";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGCR=H1/0/late,x=H1/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenView_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=/0;AGR=H1/0/late;AGCR=H1/0/late,x=/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure FilterList_OpenEdit_RowInserted_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Filter List";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row."Host No." := 'H1';
        Row.Txt := 'late';
        Row.Insert();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'NEW=/0/,x=/0;AGCR=/0/,x=/0;NEW=/0/,x=/0;AGCR=/0/,x=/0');
        Observer.Expect('next H2', 'AGR=H1/0/late;AGR=H1/0/late;AGCR=H1/0/late,x=/0;AGR=H1/0/late;AGCR=H1/0/late,x=/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenView_RowModified_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Txt := 'late';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', 'AGR=H3/1/late;AGCR=H3/1/late,x=H3/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenEdit_RowModified_HostMoves_PartReadsItFromBC29()
    var
        HostRow: Record "PG ELR Host";
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Txt := 'late';
        Row.Modify();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Host.GoToKey('H1');
        Observer.Observe('go to H1', Log.Take());
        HostRow.Get('H3');
        Host.GoToRecord(HostRow);
        Observer.Observe('go to record H3', Log.Take());
        Host.Filter.SetFilter("No.", 'H1|H2');
        Observer.Observe('filter H1|H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', 'AGR=H3/1/late;AGCR=H3/1/late,x=H3/0');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Expect('go to H1', '');
        Observer.Expect('go to record H3', '');
        Observer.Expect('filter H1|H2', '');
        Observer.Expect('value', 'late');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_ErrorInOnNewRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('NEW');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'val x=/0;NEW=H1/0/,x=/0;NEW=H1/0/,x=/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_ErrorInOnAfterGetCurrRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H List";
    begin
        Initialize('AGCR');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_ErrorInOnNewRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('NEW');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'val x=/0;NEW=H1/0/,x=/0;NEW=H1/0/,x=/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenEdit_ErrorInOnAfterGetCurrRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Card";
    begin
        Initialize('AGCR');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'val x=/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0;NEW=H1/0/,x=/0;AGCR=H1/0/,x=H1/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenEdit_ErrorInOnNewRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('NEW');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'NEW=NONE/0/,x=/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure RelCard_OpenEdit_ErrorInOnAfterGetCurrRecord_OpenSucceeds()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Rel Card";
    begin
        Initialize('AGCR');
        Host.OpenEdit();
        Observer.Observe('log', Log.Take());
        Observer.Observe('host', Host.NoCtl.Value());
        Observer.Expect('log', 'NEW=NONE/0/,x=/0;AGCR=NONE/0/,x=NONE/0');
        Observer.Expect('host', 'H1');
        Observer.Verify();
    end;

    [Test]
    procedure ConstTempRow_OpenView_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const TempRow";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstTempRow_OpenEdit_HostMoves_PartReadsNothing()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const TempRow";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Host.First();
        Observer.Observe('first H1', Log.Take());
        Host.Last();
        Observer.Observe('last H3', Log.Take());
        Observer.Expect('open', 'AGR=H3/1/t;AGR=H3/1/t;AGCR=H3/1/t,x=/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('first H1', '');
        Observer.Expect('last H3', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenView_RowDeleted_HostMoves_PartRunsNoTrigger()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenView();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Delete();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;

    [Test]
    procedure ConstRow_OpenEdit_RowDeleted_HostMoves_PartRunsNoTrigger()
    var
        Row: Record "PG ELR Row";
        Observer: Codeunit "Probe Observer";
        Host: TestPage "PG ELR H Const Row";
    begin
        Initialize('');
        Host.OpenEdit();
        Observer.Observe('open', Log.Take());
        Row.Get('H3', 1);
        Row.Delete();
        Host.Next();
        Observer.Observe('next H2', Log.Take());
        Host.Next();
        Observer.Observe('next H3', Log.Take());
        Host.Previous();
        Observer.Observe('previous H2', Log.Take());
        Observer.Observe('value', Host.P.TxtCtl.Value());
        Observer.Expect('open', 'AGR=H3/1/c;AGR=H3/1/c;AGCR=H3/1/c,x=H3/0');
        Observer.Expect('next H2', '');
        Observer.Expect('next H3', '');
        Observer.Expect('previous H2', '');
        Observer.Expect('value', '');
        Observer.Verify();
    end;
}
