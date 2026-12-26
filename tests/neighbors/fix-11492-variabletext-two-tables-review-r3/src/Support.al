// Support objects of the "XTSWrite" tests (XmlPort export whose triggers write the record of the table element).
table 78960 "XTS WHead"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[10]) { }
        field(3; Other; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Other) { }
    }
}

codeunit 78963 "XTSW State"
{
    SingleInstance = true;

    var
        Action: Text;
        Place: Text;
        Turn: Text;
        Log: Text;
        Data: Text;
        Records: Integer;
        Calls: Integer;
        Xml: Boolean;
        Filtered: Boolean;

    // Mode: <place AG, F0, F1>.<turn: 1 = first record, 2 = second record, E = every record>
    procedure RunCell(IsXml: Boolean; NewAction: Text; NewPlace: Text; NewTurn: Text; WithView: Boolean): Text
    var
        H: Record "XTS WHead";
        CrLf: Text[2];
        Ids: Text;
        Result: Text;
    begin
        Xml := IsXml;
        Action := NewAction;
        Place := NewPlace;
        Turn := NewTurn;
        Filtered := WithView;
        Log := '';
        Data := '';
        Records := 0;
        Calls := 0;
        H.DeleteAll();
        Add(10, 'A', 3);
        Add(20, 'B', 1);
        Add(30, 'C', 2);
        Commit();
        if not Codeunit.Run(Codeunit::"XTSW Run") then
            Data := 'ERR ' + CopyStr(GetLastErrorText(), 1, 120);
        H.Reset();
        if H.FindSet() then
            repeat
                Ids += Format(H.Id) + ' ';
            until H.Next() = 0;
        CrLf[1] := 13;
        CrLf[2] := 10;
        Result := Data.Replace(CrLf, '');
        if IsXml then
            Result := Compact(Result);
        exit(Place + Turn + '=' + Result + '~' + Log + '~' + Ids.TrimEnd() + ';;');
    end;

    local procedure Compact(T: Text): Text
    var
        P: Integer;
    begin
        P := StrPos(T, '<Root');
        if P = 0 then
            exit(T);
        T := CopyStr(T, P);
        while StrPos(T, '  ') > 0 do
            T := T.Replace('  ', ' ');
        T := T.Replace('> <', '><');
        exit(T.Replace('<Root>', '').Replace('</Root>', '').Replace('<Root />', '').Replace('<H>', '[').Replace('</H>', ']').Replace('<F0>', '').Replace('</F0>', ',').Replace('<F1>', '').Replace('</F1>', ''));
    end;

    local procedure Add(Id: Integer; Name: Text; Other: Integer)
    var
        H: Record "XTS WHead";
    begin
        H.Id := Id;
        H.Name := CopyStr(Name, 1, 10);
        H.Other := Other;
        H.Insert();
    end;

    procedure IsXml(): Boolean
    begin
        exit(Xml);
    end;

    procedure WithView(): Boolean
    begin
        exit(Filtered);
    end;

    procedure SetData(D: Text)
    begin
        Data := D;
    end;

    procedure Pre()
    begin
        Log += 'p ';
    end;

    procedure Get(var H: Record "XTS WHead"): Boolean
    begin
        Records += 1;
        Log += 'a' + Format(H.Id, 0, 9) + ' ';
        if Records > 6 then
            exit(true);
        Act('AG', H);
    end;

    procedure Field(var H: Record "XTS WHead"; K: Integer): Boolean
    begin
        Calls += 1;
        Log += 'f' + Format(K) + ':' + Format(H.Id, 0, 9) + ' ';
        if Calls > 30 then
            exit(true);
        Act('F' + Format(K), H);
    end;

    procedure Post(var H: Record "XTS WHead")
    begin
        Log += 'o' + Format(H.Id, 0, 9);
    end;

    local procedure Act(Here: Text; var H: Record "XTS WHead")
    begin
        if Here <> Place then
            exit;
        if (Turn <> 'E') and (Turn <> Format(Records)) then
            exit;
        case Action of
            'HIGH':
                H.Id := H.Id + 1000;
            'ZERO':
                H.Id := 0;
            'TO10':
                H.Id := 10;
            'TO30':
                H.Id := 30;
            'RENHIGH':
                H.Rename(H.Id + 1000);
            'RENMID':
                H.Rename(25);
            'RESET':
                H.Reset();
            'KEY':
                H.SetCurrentKey(Other);
            'DESC':
                H.SetAscending(Id, false);
            'KEYDESC':
                begin
                    H.SetCurrentKey(Other);
                    H.SetAscending(Other, false);
                end;
        end;
    end;
}

codeunit 78964 "XTSW Run"
{
    trigger OnRun()
    var
        S: Codeunit "XTSW State";
        H: Record "XTS WHead";
        TempBlob: Codeunit "Temp Blob";
        VarPort: XmlPort "XTSW Var";
        XmlPortX: XmlPort "XTSW Xml";
        OutS: OutStream;
        InS: InStream;
        Data: Text;
        Line: Text;
    begin
        H.SetRange(Id, 10, 20);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        if S.IsXml() then begin
            if S.WithView() then
                XmlPortX.SetTableView(H);
            XmlPortX.SetDestination(OutS);
            XmlPortX.Export();
        end else begin
            if S.WithView() then
                VarPort.SetTableView(H);
            VarPort.SetDestination(OutS);
            VarPort.Export();
        end;
        if TempBlob.HasValue() then begin
            if S.IsXml() then
                TempBlob.CreateInStream(InS, TextEncoding::UTF16)
            else
                TempBlob.CreateInStream(InS, TextEncoding::UTF8);
            while not InS.EOS() do begin
                InS.ReadText(Line);
                Data += Line;
            end;
        end;
        S.SetData(Data);
    end;
}
