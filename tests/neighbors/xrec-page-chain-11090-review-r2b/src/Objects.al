codeunit 52200 "NS11105 Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Dump(): Text
    var
        L: Text;
        T: Text;
    begin
        foreach L in Lines do
            T += L + ' ## ';
        exit(T);
    end;

    procedure Reset()
    begin
        Clear(Lines);
        Mode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Part(N: Integer): Text
    begin
        if Mode.Split(':').Count() >= N then
            exit(Mode.Split(':').Get(N));
    end;
}

codeunit 52201 "NS11105 Chain"
{
    procedure ByVal(X: Record "NS11105 Own"; R: Record "NS11105 Own")
    var
        Log: Codeunit "NS11105 Log";
    begin
        Log.Add('BV in x[' + X.Code + '/' + X.Name + '|' + X.GetFilters() + '|' + X.CurrentKey() + '] r[' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + ']');
        X.SetRange(Name, 'BV');
        R.SetRange(Name, 'BW');
        R.SetCurrentKey(Name);
        Log.Add('BV out x[' + X.GetFilters() + '|' + X.CurrentKey() + '] r[' + R.GetFilters() + '|' + R.CurrentKey() + ']');
    end;

    procedure ByValL(X: Record Location; R: Record Location)
    var
        Log: Codeunit "NS11105 Log";
    begin
        Log.Add('BV in x[' + X.Code + '/' + X.Name + '|' + X.GetFilters() + '|' + X.CurrentKey() + '] r[' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + ']');
        X.SetRange(Name, 'BV');
        R.SetRange(Name, 'BW');
        R.SetCurrentKey(Name);
        Log.Add('BV out x[' + X.GetFilters() + '|' + X.CurrentKey() + '] r[' + R.GetFilters() + '|' + R.CurrentKey() + ']');
    end;
}

table 52202 "NS11105 Own"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; "Name 2"; Text[50]) { }
        field(4; Chain; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NS11105 Log";
                Chain: Codeunit "NS11105 Chain";
                C: Record "NS11105 Own";
                S: Text;
                G2: Text;
                F: Text;
            begin
                if Log.Part(1) = 'TV' then
                    case Log.Part(2) of
                        'rset':
                            begin Rec.SetRange(Name, 'R'); end;
                        'xset':
                            begin xRec.SetRange(Name, 'Q'); end;
                        'xkey':
                            begin xRec.SetCurrentKey(Name); end;
                        'xfg2':
                            begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                    end;
                S := 'TV';
                C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                Log.Add(S);
            end;
        }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'TI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'rfg2':
                    begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                'rmark':
                    begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                'rreset':
                    begin Rec.Reset(); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xdesc':
                    begin xRec.Ascending(false); end;
                'byval':
                    begin Chain.ByVal(xRec, Rec); end;
                'rsetf':
                    begin Rec.SetFilter(Name, 'R*'); end;
                'xsetf':
                    begin xRec.SetFilter(Name, 'Q*'); end;
            end;
        S := 'TI';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'TM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'rfg2':
                    begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                'rmark':
                    begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                'rreset':
                    begin Rec.Reset(); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xdesc':
                    begin xRec.Ascending(false); end;
                'byval':
                    begin Chain.ByVal(xRec, Rec); end;
            end;
        S := 'TM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'TD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'rfg2':
                    begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                'rmark':
                    begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                'rreset':
                    begin Rec.Reset(); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xdesc':
                    begin xRec.Ascending(false); end;
            end;
        S := 'TD';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'TR' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'rfg2':
                    begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                'rmark':
                    begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                'rreset':
                    begin Rec.Reset(); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xdesc':
                    begin xRec.Ascending(false); end;
            end;
        S := 'TR';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    procedure ProcDump()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'TP' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'rfg2':
                    begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                'rmark':
                    begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                'rreset':
                    begin Rec.Reset(); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xdesc':
                    begin xRec.Ascending(false); end;
                'byval':
                    begin Chain.ByVal(xRec, Rec); end;
            end;
        S := 'TP';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;
}

codeunit 52203 "NS11105 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SBI(var Rec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SBI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
            end;
        S := 'SBI';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnAfterInsertEvent', '', false, false)]
    local procedure SAI(var Rec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SAI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
            end;
        S := 'SAI';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SBM(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SBM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'SBM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnAfterModifyEvent', '', false, false)]
    local procedure SAM(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SAM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
            end;
        S := 'SAM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SBD(var Rec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SBD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
            end;
        S := 'SBD';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SAD(var Rec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SAD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
            end;
        S := 'SAD';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SBR(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SBR' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
            end;
        S := 'SBR';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnAfterRenameEvent', '', false, false)]
    local procedure SAR(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; RunTrigger: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SAR' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
            end;
        S := 'SAR';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnBeforeValidateEvent', 'Chain', false, false)]
    local procedure SBV(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SBV' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
            end;
        S := 'SBV';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NS11105 Own", 'OnAfterValidateEvent', 'Chain', false, false)]
    local procedure SAV(var Rec: Record "NS11105 Own"; var xRec: Record "NS11105 Own"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11105 Log";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'SAV' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
            end;
        S := 'SAV';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;
}

tableextension 52204 "NS11105 Location Ext" extends Location
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EBI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EBI';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EI';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EAI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EAI';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnBeforeModify()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EBM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EBM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EAM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EAM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EBD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EBD';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'ED' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'ED';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EAD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EAD';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EBR' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EBR';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'ER' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'ER';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EAR' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
            end;
        S := 'EAR';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    procedure ProcDumpE()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'EP' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xfg2':
                    begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                'xreset':
                    begin xRec.Reset(); end;
                'xmark':
                    begin xRec.Mark(true); end;
                'byvall':
                    begin Chain.ByValL(xRec, Rec); end;
            end;
        S := 'EP';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;
}

page 52205 "NS11105 Own Card"
{
    PageType = Card;
    SourceTable = "NS11105 Own";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PO' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PO';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PN' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PN';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PI' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PI';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PM' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PM';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PD' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PD';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
        exit(true);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NS11105 Log";
        Chain: Codeunit "NS11105 Chain";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        if Log.Part(1) = 'PG' then
            case Log.Part(2) of
                'rset':
                    begin Rec.SetRange(Name, 'R'); end;
                'rkey':
                    begin Rec.SetCurrentKey(Name); end;
                'xset':
                    begin xRec.SetRange(Name, 'Q'); end;
                'xkey':
                    begin xRec.SetCurrentKey(Name); end;
                'xreset':
                    begin xRec.Reset(); end;
            end;
        S := 'PG';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;
}
