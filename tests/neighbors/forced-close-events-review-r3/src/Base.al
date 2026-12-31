codeunit 93100 "GQ Trace"
{
    SingleInstance = true;

    var
        Lines: Text;
        Veto: Boolean;
        Place: Text;
        What: Text;
        Bind: Text;
        Armed: Integer;

    procedure Init(var Row: Record "GQ Head"; Base: Integer; Rows: Integer; NewPlace: Text; NewWhat: Text)
    var
        Line: Record "GQ Line";
        I: Integer;
    begin
        Armed := 0;
        Veto := false;
        Place := '';
        Bind := '';
        Sweep();
        Sweep();
        Row.DeleteAll();
        Line.DeleteAll();
        for I := 1 to Rows do begin
            Row.Id := Base * 100 + I * 10;
            Row.Insert();
            Line.HeadId := Row.Id;
            Line.LineNo := 1;
            Line.Insert();
        end;
        Row.Get(Base * 100 + 10);
        Lines := '';
        Place := NewPlace;
        What := NewWhat;
        Armed := Base;
        ClearLastError();
    end;

    local procedure Sweep()
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
    begin
        Row.DeleteAll();
        Row.Id := 99910;
        Row.Insert();
        P.OpenEdit();
        P.Delete.Invoke();
    end;

    procedure SetVeto()
    begin
        Veto := true;
    end;

    procedure SetBind(NewBind: Text)
    begin
        Bind := NewBind;
    end;

    procedure GetBind(): Text
    begin
        exit(Bind);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Query(var Row: Record "GQ Head"; var AllowClose: Boolean)
    begin
        Add('E.query ' + State(Row));
        Act('q', Row);
        if Veto then
            AllowClose := false;
    end;

    procedure Closed(var Row: Record "GQ Head")
    begin
        Add('E.close ' + State(Row));
        Act('c', Row);
    end;

    procedure Act(Here: Text; var Row: Record "GQ Head")
    var
        Info: ErrorInfo;
        Zero: Integer;
        Deleted: Integer;
    begin
        if (StrPos('|' + Place + '|', '|' + Here + '|') = 0) or (Armed = 0) then
            exit;
        if (Row.Id <> 0) and (Row.Id div 100 <> Armed) then
            exit;
        Deleted := Armed * 100 + 10;
        case What of
            'msg':
                Message('said in ' + Here);
            'menu':
                Add('menu=' + Format(StrMenu('a,b', 1)));
            'cf':
                Add('confirm=' + Format(Confirm('sure'), 0, 9));
            'rm':
                Add('modal=' + Format(Page.RunModal(Page::"GQ Other")));
            'run':
                Page.Run(Page::"GQ Other");
            'err':
                Error('raised in ' + Here);
            'get':
                Row.Get(Deleted);
            'set':
                Row.Id := Deleted;
            'mod':
                begin
                    Row.Id := Deleted;
                    Row.Modify();
                end;
            'fe':
                Row.FieldError(Id);
            'div':
                Zero := 1 div Zero;
            'info':
                begin
                    Info.Message('info raised');
                    Error(Info);
                end;
            'modok':
                begin
                    Row.Val += 1;
                    Row.Modify();
                end;
            'moderr':
                begin
                    Row.Val += 1;
                    Row.Modify();
                    Error('raised in ' + Here);
                end;
            'setv':
                Row.Val += 1;
        end;
        Add('after ' + Here);
    end;

    procedure PartAct(Here: Text; HeadId: Integer)
    var
        Row: Record "GQ Head";
    begin
        Row.Id := HeadId;
        Act(Here, Row);
    end;

    procedure State(var Row: Record "GQ Head"): Text
    var
        Stored: Record "GQ Head";
    begin
        if Stored.Get(Row.Id) then
            exit(Format(Row.Id) + ' true v' + Format(Row.Val) + '/' + Format(Stored.Val));
        exit(Format(Row.Id) + ' false v' + Format(Row.Val));
    end;

    procedure Done(Ok: Boolean)
    begin
        if Ok then
            Add('ok')
        else
            Add('raised');
        Add('err=' + GetLastErrorCode() + '|' + GetLastErrorText());
        ClearLastError();
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Lines;
        Lines := '';
        exit(Result);
    end;

    procedure Finish()
    var
        Row: Record "GQ Head";
    begin
        Armed := 0;
        Error('OBS rows=%1 %2', Row.Count(), Take());
    end;
}

table 93100 "GQ Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Val; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 93101 "GQ Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; HeadId; Integer) { }
        field(2; LineNo; Integer) { }
    }
    keys { key(PK; HeadId, LineNo) { Clustered = true; } }
}

page 93130 "GQ Other"
{
    PageType = Card;

    layout { area(Content) { } }
}
