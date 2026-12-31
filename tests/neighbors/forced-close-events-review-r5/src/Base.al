// The blank record of a page whose row an action took away: source x action route x row x close code.
table 93300 "GT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 93300 "GT Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        Act: Text;
        Mode: Text;
        Rows: Integer;

    procedure Start(NewAct: Text; NewRows: Integer)
    var
        Row: Record "GT Row";
    begin
        Log := '';
        Mode := '';
        Act := NewAct;
        Rows := NewRows;
        Row.DeleteAll();
        Fill(Row);
    end;

    procedure Fill(var Row: Record "GT Row")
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

    procedure Which(): Text
    begin
        exit(Act);
    end;

    // V: the subscriber vetoes. E: it raises. W: the page extension vetoes. Empty: nobody does.
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Is(Asked: Text): Boolean
    begin
        exit(Mode = Asked);
    end;

    procedure Query(var Row: Record "GT Row"; var AllowClose: Boolean)
    begin
        Add('E.query ' + State(Row));
        if Mode = 'V' then
            AllowClose := false;
        if Mode = 'E' then
            Error('boom');
    end;

    procedure Add(Line: Text)
    begin
        Log += Line + ';';
    end;

    procedure Take(): Text
    begin
        exit(Log);
    end;

    procedure State(var Row: Record "GT Row"): Text
    begin
        exit(Format(Row.Id) + ':' + Format(Row.Num) + ' c' + Format(Row.Count()));
    end;
}

codeunit 93301 "GT Delete"
{
    TableNo = "GT Row";

    trigger OnRun()
    var
        T: Codeunit "GT Trace";
    begin
        T.Add('run ' + T.State(Rec) + ' ' + Format(Rec.IsTemporary(), 0, 9));
        Rec.Delete();
    end;
}

codeunit 93302 "GT Leave"
{
    TableNo = "GT Row";

    trigger OnRun()
    var
        T: Codeunit "GT Trace";
    begin
        T.Add('run ' + T.State(Rec) + ' ' + Format(Rec.IsTemporary(), 0, 9));
        Rec.Num := 8;
        Rec.Modify();
    end;
}

codeunit 93303 "GT Subs"
{
    var
        T: Codeunit "GT Trace";

    [EventSubscriber(ObjectType::Page, Page::"GT S", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryS(var Rec: Record "GT Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GT S", 'OnClosePageEvent', '', false, false)]
    local procedure CloseS(var Rec: Record "GT Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GT ST", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryST(var Rec: Record "GT Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GT ST", 'OnClosePageEvent', '', false, false)]
    local procedure CloseST(var Rec: Record "GT Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;
}

// The runner has no code for this subscriber: it refuses `continue` beside a TryFunction named Continue.
codeunit 93304 "GT Subs No Code"
{
    var
        T: Codeunit "GT Trace";

    [EventSubscriber(ObjectType::Page, Page::"GT U", 'OnClosePageEvent', '', false, false)]
    local procedure CloseU(var Rec: Record "GT Row")
    var
        I: Integer;
    begin
        T.Add('E.close ' + T.State(Rec));
        for I := 1 to 1 do
            if I = 2 then
                continue;
    end;

    [TryFunction]
    local procedure Continue()
    begin
    end;
}
