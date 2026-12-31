// A card closed because its row was deleted: what Rec holds in the close code and for the caller.
table 93400 "GC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
        key(ByNum; Num) { }
    }
}

table 93401 "GC Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; No; Integer) { }
    }
    keys { key(PK; Id, No) { } }
}

codeunit 93400 "GC Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        Op: Text;
        RunObj: Boolean;
        Rows: Integer;

    procedure Start(NewOp: Text; NewRows: Integer; NewRunObj: Boolean)
    var
        Row: Record "GC Row";
        Line: Record "GC Line";
        I: Integer;
    begin
        Log := '';
        Op := NewOp;
        Rows := NewRows;
        RunObj := NewRunObj;
        Row.DeleteAll();
        Line.DeleteAll();
        Fill(Row);
        for I := 1 to Rows do begin
            Line.Id := I;
            Line.No := 1;
            Line.Insert();
        end;
    end;

    procedure Fill(var Row: Record "GC Row")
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

    procedure MarkOnOpen(var Row: Record "GC Row")
    begin
        if Op <> 'MarkOpen' then
            exit;
        if Row.FindSet() then
            repeat
                Row.Mark(true);
            until Row.Next() = 0;
        Row.MarkedOnly(true);
        if Row.FindFirst() then;
    end;

    procedure Which(): Text
    begin
        exit(Op);
    end;

    procedure UsesRunObject(): Boolean
    begin
        exit(RunObj);
    end;

    procedure Add(Line: Text)
    begin
        Log += Line + ';';
    end;

    procedure Take(): Text
    begin
        exit(Log);
    end;

    procedure State(var Row: Record "GC Row"): Text
    begin
        exit(Format(Row.Id) + ':' + Format(Row.Num) + ' c' + Format(Row.Count()));
    end;
}

codeunit 93401 "GC Ops"
{
    var
        T: Codeunit "GC Trace";

    procedure Apply(var Row: Record "GC Row")
    begin
        case T.Which() of
            'Del', 'MarkOpen':
                Row.Delete();
            'WDel':
                begin
                    Row.Num := 9;
                    Row.Delete();
                end;
            'VDel':
                begin
                    Row.Validate(Num, 9);
                    Row.Delete();
                end;
            'DelW':
                begin
                    Row.Delete();
                    Row.Num := 9;
                end;
            'MarkDel':
                begin
                    Row.Mark(true);
                    Row.MarkedOnly(true);
                    Row.Delete();
                end;
            'RangeIn':
                begin
                    Row.SetRange(Id, Row.Id);
                    Row.Delete();
                end;
            'RangeOut':
                begin
                    Row.SetRange(Id, 99);
                    Row.Delete();
                end;
            'Reset':
                begin
                    Row.Reset();
                    Row.Delete();
                end;
            'Key':
                begin
                    Row.SetCurrentKey(Num);
                    Row.Delete();
                end;
            'Desc':
                begin
                    Row.Ascending(false);
                    Row.Delete();
                end;
            else
                Error('unknown op %1', T.Which());
        end;
        T.Add('did ' + T.State(Row));
    end;
}

codeunit 93402 "GC Run"
{
    TableNo = "GC Row";

    trigger OnRun()
    var
        T: Codeunit "GC Trace";
        Ops: Codeunit "GC Ops";
    begin
        T.Add('run ' + T.State(Rec) + ' ' + Format(Rec.IsTemporary(), 0, 9));
        Ops.Apply(Rec);
    end;
}

codeunit 93403 "GC Subs"
{
    EventSubscriberInstance = Manual;

    var
        T: Codeunit "GC Trace";

    [EventSubscriber(ObjectType::Page, Page::"GC TBS", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q1(var Rec: Record "GC Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC TBS", 'OnClosePageEvent', '', false, false)]
    local procedure C1(var Rec: Record "GC Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC TNS", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q2(var Rec: Record "GC Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC TNS", 'OnClosePageEvent', '', false, false)]
    local procedure C2(var Rec: Record "GC Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC DBS", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q3(var Rec: Record "GC Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC DBS", 'OnClosePageEvent', '', false, false)]
    local procedure C3(var Rec: Record "GC Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC DNS", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Q4(var Rec: Record "GC Row"; var AllowClose: Boolean)
    begin
        T.Add('E.query ' + T.State(Rec));
    end;

    [EventSubscriber(ObjectType::Page, Page::"GC DNS", 'OnClosePageEvent', '', false, false)]
    local procedure C4(var Rec: Record "GC Row")
    begin
        T.Add('E.close ' + T.State(Rec));
    end;
}
