table 78700 "NPC Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78701 "NPC Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Refuses: Text;

    procedure Start(WhoRefuses: Text)
    var
        Row: Record "NPC Row";
    begin
        Trace := '';
        Refuses := WhoRefuses;
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;

    procedure Ask(Who: Text): Boolean
    begin
        Note(Who + '.q');
        exit(Refuses <> Who);
    end;

    procedure AllowAll()
    begin
        Refuses := '';
    end;

    procedure Note(What: Text)
    begin
        if Trace <> '' then
            Trace += '|';
        Trace += What;
    end;

    procedure Check(Expected: Text)
    begin
        if Trace <> Expected then
            Error('expected [%1] but was [%2]', Expected, Trace);
    end;
}

codeunit 78702 "NPC Subscriber"
{
    // Part C has a subscriber only for its query, next to its own trigger.
    [EventSubscriber(ObjectType::Page, Page::"NPC Part C", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryC(var Rec: Record "NPC Row"; var AllowClose: Boolean)
    var
        Log: Codeunit "NPC Log";
    begin
        if not Log.Ask('Ce') then
            AllowClose := false;
    end;
}

page 78703 "NPC Part A"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        exit(Log.Ask('A'));
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NPC Log";
    begin
        Log.Note('A.c');
    end;
}

page 78704 "NPC Part B"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        exit(Log.Ask('B'));
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NPC Log";
    begin
        Log.Note('B.c');
    end;
}

page 78705 "NPC Part C"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        exit(Log.Ask('C'));
    end;
}

page 78706 "NPC Part Plain"
{
    PageType = ListPart;
    SourceTable = "NPC Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78710 "NPC Card"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(B; "NPC Part B") { ApplicationArea = All; }
        }
    }
    actions { area(Processing) { action(CloseIt) { ApplicationArea = All; trigger OnAction() begin CurrPage.Close(); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NPC Log";
    begin
        exit(Log.Ask('H'));
    end;
}

page 78711 "NPC Card Source"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(B; "NPC Part B") { ApplicationArea = All; }
        }
    }
}

page 78712 "NPC List FactBox"
{
    PageType = List;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
            part(A; "NPC Part A") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(B; "NPC Part B") { ApplicationArea = All; } }
    }
}

page 78713 "NPC Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NPC Row";
    layout
    {
        area(Content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(B; "NPC Part B") { ApplicationArea = All; }
        }
    }
}

page 78714 "NPC Card Hidden"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(A; "NPC Part A") { ApplicationArea = All; }
            part(B; "NPC Part B") { ApplicationArea = All; }
            part(P; "NPC Part Plain") { ApplicationArea = All; Visible = Shown; }
        }
    }

    var
        Shown: Boolean;
}

page 78715 "NPC Card Subscriber"
{
    PageType = Card;
    layout { area(Content) { part(C; "NPC Part C") { ApplicationArea = All; } } }
}
