// A page with a part, closed by BC because its row is gone: the objects of the measured close cells.
table 86640 "RP Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[30]) { }
        field(3; Kind; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 86641 "RP Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Txt; Text[30]) { }
    }
    keys { key(PK; "No.", "Line No.") { } }
}

codeunit 86640 "RP State"
{
    SingleInstance = true;

    var
        Buf: Text;
        Faults: Text;

    procedure Setup(NewFaults: Text)
    begin
        Faults := ';' + NewFaults;
        Buf := '';
    end;

    procedure ClearFaults()
    begin
        Faults := '';
    end;

    procedure Add(T: Text)
    begin
        Buf += T + ' ';
    end;

    procedure Take() T: Text
    begin
        T := Buf.Trim();
        Buf := '';
    end;

    local procedure Has(Where: Text; Answer: Text): Boolean
    begin
        exit(Faults.Contains(';' + Where + '=' + Answer + ';'));
    end;

    local procedure Raise(Where: Text)
    begin
        if Has(Where, 'err') then
            Error('%1 raised', Where);
    end;

    procedure QueryClose(Tag: Text; CloseAction: Text): Boolean
    begin
        Add('Q' + Tag + ':' + CloseAction);
        Raise('Q' + Tag);
        exit(not Has('Q' + Tag, 'no'));
    end;

    procedure Closing(Tag: Text)
    begin
        Add('Z' + Tag);
        Raise('Z' + Tag);
    end;
}

codeunit 86641 "RP Subscriber"
{
    var
        State: Codeunit "RP State";

    [EventSubscriber(ObjectType::Page, Page::"RP Host", 'OnClosePageEvent', '', false, false)]
    local procedure OnCloseHost(var Rec: Record "RP Row")
    begin
        State.Closing('hs');
    end;

    [EventSubscriber(ObjectType::Page, Page::"RP Part A", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryPart(var Rec: Record "RP Line"; var AllowClose: Boolean)
    begin
        if not State.QueryClose('as', Rec."No.") then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"RP Part A", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosePart(var Rec: Record "RP Line")
    begin
        State.Closing('as');
    end;
}

page 86640 "RP Part A"
{
    PageType = ListPart;
    SourceTable = "RP Line";
    layout
    {
        area(Content)
        {
            repeater(R) { field(Txt; Rec.Txt) { ApplicationArea = All; } }
        }
    }
    var
        State: Codeunit "RP State";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(State.QueryClose('a', Format(CloseAction)));
    end;

    trigger OnClosePage()
    begin
        State.Closing('a');
    end;
}

page 86645 "RP Host"
{
    PageType = Card;
    SourceTable = "RP Row";
    SourceTableView = where(Kind = const('A'));
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(A; "RP Part A") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Own) { ApplicationArea = All; trigger OnAction() begin State.Add('own'); end; }
        }
    }
    var
        State: Codeunit "RP State";

    trigger OnAfterGetRecord()
    begin
        State.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        State.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(State.QueryClose('h', Format(CloseAction)));
    end;

    trigger OnClosePage()
    begin
        State.Closing('h');
    end;
}

page 86651 "RP Writer"
{
    PageType = Card;
    SourceTable = "RP Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Del)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Row: Record "RP Row";
                begin
                    Row.Get('X');
                    Row.Delete();
                    Commit();
                end;
            }
        }
    }
}
