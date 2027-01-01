// The place of the deleted row among the rows of the view (the cells of corpus PR 3193, codeunit "LT GPO Tests").
table 93550 "GP Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
    keys { key(PK; Id) { } }
}

table 93551 "GP Line"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 93550 "GP Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        Mode: Text;
        Rows: Integer;
        Pos: Integer;
        Nav: Boolean;

    procedure Start(NewMode: Text; NewRows: Integer; NewPos: Integer; NewNav: Boolean)
    var
        Row: Record "GP Row";
        Line: Record "GP Line";
        I: Integer;
    begin
        Log := '';
        Mode := NewMode;
        Rows := NewRows;
        Pos := NewPos;
        Nav := NewNav;
        Row.DeleteAll();
        Line.DeleteAll();
        Fill(Row);
        for I := 1 to Rows do begin
            Line.Id := I;
            Line.Insert();
        end;
    end;

    procedure Fill(var Row: Record "GP Row")
    var
        I: Integer;
    begin
        for I := 1 to Rows do begin
            Row.Id := I;
            Row.Num := 7;
            Row.Insert();
        end;
        if Row.FindFirst() then;
    end;

    procedure Open(var Row: Record "GP Row")
    begin
        Fill(Row);
        if not Nav then
            Row.Get(Pos);
    end;

    procedure Navigates(): Boolean
    begin
        exit(Nav);
    end;

    procedure Position(): Integer
    begin
        exit(Pos);
    end;

    procedure Delete(var Row: Record "GP Row")
    var
        Cur: Integer;
    begin
        if Mode = 'moth' then begin
            Cur := Row.Id;
            Row.Get(Cur - 1);
            Row.Mark(true);
            Row.Get(Cur);
            Row.MarkedOnly(true);
        end;
        if Mode = 'desc' then
            Row.Ascending(false);
        Row.Delete();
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

    procedure State(var Row: Record "GP Row"): Text
    begin
        exit(Format(Row.Id) + ':' + Format(Row.Num) + 'c' + Format(Row.Count()));
    end;
}

codeunit 93551 "GP Run"
{
    TableNo = "GP Row";

    trigger OnRun()
    var
        T: Codeunit "GP Trace";
    begin
        T.Delete(Rec);
    end;
}

codeunit 93552 "GP Subs"
{
    var
        T: Codeunit "GP Trace";

    [EventSubscriber(ObjectType::Page, Page::"GP Temp", 'OnClosePageEvent', '', false, false)]
    local procedure CloseTemp(var Rec: Record "GP Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GP Temp Part", 'OnClosePageEvent', '', false, false)]
    local procedure CloseTempPart(var Rec: Record "GP Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GP Db", 'OnClosePageEvent', '', false, false)]
    local procedure CloseDb(var Rec: Record "GP Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GP Db Move", 'OnClosePageEvent', '', false, false)]
    local procedure CloseDbMove(var Rec: Record "GP Row")
    begin
        T.Add('Ec ' + T.State(Rec));
    end;
}

page 93555 "GP Db Move"
{
    PageType = Card;
    SourceTable = "GP Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { ApplicationArea = All; trigger OnAction() begin T.Delete(Rec); end; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FindLast();
    end;

    var
        T: Codeunit "GP Trace";
}

page 93550 "GP Lines"
{
    PageType = ListPart;
    SourceTable = "GP Line";
    layout { area(Content) { repeater(G) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 93551 "GP Temp"
{
    PageType = Card;
    SourceTable = "GP Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin T.Delete(Rec); end; } } }
    trigger OnOpenPage() begin T.Open(Rec); end;

    var
        T: Codeunit "GP Trace";
}

page 93552 "GP Temp Part"
{
    PageType = Card;
    SourceTable = "GP Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "GP Lines") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin T.Delete(Rec); end; } } }
    trigger OnOpenPage() begin T.Open(Rec); end;

    var
        T: Codeunit "GP Trace";
}

page 93554 "GP Read"
{
    PageType = Card;
    SourceTable = "GP Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions { area(Processing) { action(DelA) { ApplicationArea = All; trigger OnAction() begin T.Delete(Rec); end; } } }

    trigger OnAfterGetRecord()
    begin
    end;

    var
        T: Codeunit "GP Trace";
}

page 93553 "GP Db"
{
    PageType = Card;
    SourceTable = "GP Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { ApplicationArea = All; trigger OnAction() begin T.Delete(Rec); end; }
            action(DelR) { ApplicationArea = All; RunObject = codeunit "GP Run"; }
        }
    }

    var
        T: Codeunit "GP Trace";
}
