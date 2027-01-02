// The page of the cells. Every other page below flips one fact of it.
page 50100 "NB List"
{
    PageType = List;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        L: Codeunit "NB Log";
                    begin
                        if L.Mode() = 'SAVE' then begin
                            Rec.Status := 'x';
                            CurrPage.SaveRecord();
                        end else
                            W.Change(Rec);
                    end;

                    trigger OnAssistEdit()
                    begin
                        W.Change(Rec);
                    end;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        W.Change(Rec);
                    end;
                }
            }
        }
    }

    var
        W: Codeunit "NB Work";
}

page 50101 "NB CurrRec"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetCurrRecord() begin end;
}

page 50102 "NB Find"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}

page 50103 "NB Step"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}

page 50104 "NB Query"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}

page 50105 "NB Subscribed Modify"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50106 "NB Subscribed Close"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50107 "NB Subscribed Read"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetRecord() begin end;
}

page 50108 "NB Update"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); CurrPage.Update(false); end; } } } }
    var W: Codeunit "NB Work";
}

page 50109 "NB OnModify"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnModifyRecord(): Boolean begin W.Note('pageM'); end;
}

page 50110 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    var W: Codeunit "NB Work";
}

page 50111 "NB Card Denied"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { trigger OnDrillDown() begin CurrPage.SaveRecord(); end; } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin W.Note('act'); end; } } }
    var W: Codeunit "NB Work";
}

page 50127 "NB Card Temp OnModify"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    var W: Codeunit "NB Work";
    trigger OnOpenPage()
    var I: Integer;
    begin
        for I := 1 to 3 do begin
            Rec."No." := I;
            Rec.Status := 'n' + Format(I);
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;
    trigger OnModifyRecord(): Boolean begin W.Note('pm'); exit(true); end;
}

page 50128 "NB Card Db OnModify"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    var W: Codeunit "NB Work";
    trigger OnModifyRecord(): Boolean begin W.Note('pm'); exit(true); end;
}

page 50123 "NB Card Denied Query"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    var W: Codeunit "NB Work";
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin W.Note('query'); exit(true); end;
}

page 50124 "NB Card Denied CurrRec"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetCurrRecord() begin W.Note('curr'); end;
}

page 50125 "NB Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } }
}

page 50126 "NB Card Denied Part"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB Lines") { } } }
    var W: Codeunit "NB Work";
}

page 50112 "NB Not Editable"
{
    PageType = List;
    SourceTable = "NB Row";
    Editable = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50113 "NB Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50114 "NB Host"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } part(Lines; "NB List") { } } }
}

page 50115 "NB Read Only"
{
    PageType = List;
    SourceTable = "NB Row";
    Editable = false;
    ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50116 "NB Denied"
{
    PageType = List;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
}

page 50117 "NB Denied OnModify"
{
    PageType = List;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin W.Change(Rec); end; } } } }
    var W: Codeunit "NB Work";
    trigger OnModifyRecord(): Boolean begin W.Note('pageM'); end;
}

page 50118 "NB Quiet List"
{
    PageType = List;
    SourceTable = "NB Quiet";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown()
                    begin
                        Rec.Status := 'x';
                        Rec.Modify();
                    end;
                }
            }
        }
    }
}

page 50119 "NB Blob List"
{
    PageType = List;
    SourceTable = "NB Blob";
    SourceTableTemporary = true;
    Editable = false;
    ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin end; } } } }
    actions { area(Processing) { action(Store) { trigger OnAction() begin Rec.Status := 'x'; Rec.Modify(); end; } } }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); end;
}

// Cells H7_B3_XM_Close: allows modify, not editable; the action stores the row.
page 50120 "NB Blob Store"
{
    PageType = List;
    SourceTable = "NB Blob";
    SourceTableTemporary = true;
    Editable = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    actions { area(Processing) { action(Store) { trigger OnAction() begin Rec.Status := 'x'; Rec.Modify(); end; } } }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); end;
}

// Its neighbor with OnModifyRecord: not measured, main's answer.
page 50121 "NB Blob Store OnModify"
{
    PageType = List;
    SourceTable = "NB Blob";
    SourceTableTemporary = true;
    Editable = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    actions { area(Processing) { action(Store) { trigger OnAction() begin Rec.Status := 'x'; Rec.Modify(); end; } } }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); end;
    trigger OnModifyRecord(): Boolean begin Rec.Status := 'pm'; exit(true); end;
}

// An action and a filter on a row the drill-down changed (cells LS_Held_X, LS_Held_FIL).
page 50122 "NB Held List"
{
    PageType = List;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { trigger OnDrillDown() begin Rec.Status := 'x'; end; } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Rec.Status += 'a'; end; } } }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); Rec."No." := 2; Rec.Insert(); Rec.FindFirst(); end;
}

// A part with OnFindRecord and OnNextRecord that its host fills before the first read, Rec on the last of three rows.
page 50129 "NB Filled Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin end;
    procedure Fill()
    var I: Integer;
    begin
        Rec.DeleteAll();
        for I := 1 to 3 do begin Rec."No." := I; Rec.Insert(); end;
        Rec.Get(3);
    end;
}

page 50130 "NB Filled Host"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { }
            field(Status; Rec.Status) { trigger OnDrillDown() begin Rec.Status := 'x'; end; }
            field(Store; 's') { trigger OnDrillDown() begin Rec.Status := 'x'; Rec.Modify(true); end; }
            part(Lines; "NB Filled Lines") { }
        }
    }
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Fill(); end;
}
