// Five rows; the page is given row 3 (the cells of the standalone probe "Given" of the entry forced-close-events).
table 93570 "GV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 93570 "GV Trace"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Start()
    var
        Row: Record "GV Row";
        I: Integer;
    begin
        Log := '';
        Row.DeleteAll();
        for I := 1 to 5 do begin
            Row.Id := I;
            Row.Num := 7;
            Row.Insert();
        end;
    end;

    procedure Add(Line: Text)
    begin
        Log += Line + ';';
    end;

    procedure Check(Want: Text)
    begin
        if Log <> Want then
            Error('expected <%1> got <%2>', Want, Log);
    end;

    procedure State(var Row: Record "GV Row"): Text
    begin
        exit(Format(Row.Id) + ':' + Format(Row.Num) + 'c' + Format(Row.Count()));
    end;
}

codeunit 93571 "GV Run"
{
    TableNo = "GV Row";

    trigger OnRun()
    begin
        Rec.Delete();
    end;
}

codeunit 93572 "GV Subs"
{
    var
        T: Codeunit "GV Trace";

    [EventSubscriber(ObjectType::Page, Page::"GV Db", 'OnClosePageEvent', '', false, false)]
    local procedure CloseDb(var Rec: Record "GV Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GV With Part", 'OnClosePageEvent', '', false, false)]
    local procedure ClosePart(var Rec: Record "GV Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GV With Box", 'OnClosePageEvent', '', false, false)]
    local procedure CloseBox(var Rec: Record "GV Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GV Repeater",'OnClosePageEvent', '', false, false)]
    local procedure CloseRepeater(var Rec: Record "GV Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GV Asks", 'OnClosePageEvent', '', false, false)]
    local procedure CloseAsks(var Rec: Record "GV Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;
}

page 93570 "GV Db"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; }
            action(DelR) { ApplicationArea = All; RunObject = codeunit "GV Run"; }
            action(DelSwap) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); Rec.Get(5); end; }
        }
    }
}

page 93571 "GV Lines"
{
    PageType = ListPart;
    SourceTable = "GV Row";
    layout { area(Content) { repeater(G) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
}

page 93572 "GV With Part"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "GV Lines") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }
}

page 93576 "GV Box"
{
    PageType = CardPart;
    SourceTable = "GV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
}

page 93577 "GV With Box"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Box; "GV Box") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }
}

page 93573 "GV Repeater"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout { area(Content) { repeater(G) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }
}

page 93574 "GV Asks"
{
    PageType = Card;
    SourceTable = "GV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        T.Add('q ' + Format(CloseAction));
        exit(true);
    end;

    var
        T: Codeunit "GV Trace";
}

page 93575 "GV List"
{
    PageType = List;
    SourceTable = "GV Row";
    layout { area(Content) { repeater(G) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(OpenCard) { ApplicationArea = All; RunObject = page "GV Db"; RunPageOnRec = true; } } }
}
