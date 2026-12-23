codeunit 52170 "NS11090 Log"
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

codeunit 52171 "NS11090 Chain"
{
    procedure Read(var Loc: Record Location; Tag: Text)
    var
        Log: Codeunit "NS11090 Log";
    begin
        Log.Add(Tag + ' cu ' + Loc.ReadXRecM());
    end;
}

codeunit 52172 "NS11090 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Location, 'OnBeforeValidateEvent', 'NS11090 Chain', false, false)]
    local procedure SubB(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11090 Log";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        case Log.Part(3) of
            'sbx':
                begin xRec.SetRange(Name, 'Q'); end;
            'sbr':
                begin Rec.SetRange(Name, 'R'); end;
        end;
        S := 'SB';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::Location, 'OnBeforeValidateEvent', 'NS11090 Chain P', false, false)]
    local procedure SubPB(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11090 Log";
        Chain: Codeunit "NS11090 Chain";
    begin
        case Log.Part(2) of
            'direct':
                Log.Add('PB ' + Rec.ReadXRecM());
            'cu':
                Chain.Read(Rec, 'PB');
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::Location, 'OnAfterValidateEvent', 'NS11090 Chain', false, false)]
    local procedure SubA(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11090 Log";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        case Log.Part(3) of
            'sax':
                begin xRec.SetRange(Name, 'Q'); end;
            'sar':
                begin Rec.SetRange(Name, 'R'); end;
        end;
        S := 'SA';
        C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    [EventSubscriber(ObjectType::Table, Database::Location, 'OnAfterValidateEvent', 'NS11090 Chain P', false, false)]
    local procedure SubPA(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NS11090 Log";
        Chain: Codeunit "NS11090 Chain";
    begin
        case Log.Part(2) of
            'direct':
                Log.Add('PA ' + Rec.ReadXRecM());
            'cu':
                Chain.Read(Rec, 'PA');
        end;
    end;
}

tableextension 52173 "NS11090 Location Ext" extends Location
{
    fields
    {
        field(52170; "NS11090 Chain"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NS11090 Log";
                C: Record Location;
                S: Text;
                G2: Text;
                F: Text;
            begin
                case Log.Part(3) of
                    'xsetrange':
                        begin xRec.SetRange(Name, 'Q'); end;
                    'rsetrange':
                        begin Rec.SetRange(Name, 'R'); end;
                    'xsetkey':
                        begin xRec.SetCurrentKey(Name); end;
                    'rsetkey':
                        begin Rec.SetCurrentKey(Name); end;
                    'xfg2':
                        begin xRec.FilterGroup(2); xRec.SetRange(Name, 'Q'); end;
                    'rfg2':
                        begin Rec.FilterGroup(2); Rec.SetRange(Name, 'R'); end;
                    'xreset':
                        begin xRec.Reset(); end;
                    'rreset':
                        begin Rec.Reset(); end;
                    'xmark':
                        begin xRec.Mark(true); end;
                    'rmarkedonly':
                        begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                    'xdesc':
                        begin xRec.Ascending(false); end;
                end;
                S := 'V';
                C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                Log.Add(S);
            end;
        }
        field(52171; "NS11090 Chain P"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NS11090 Log";
            begin
                Log.Add('P r=' + Code + '/' + Name);
            end;
        }
        field(52172; "NS11090 Chain W"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NS11090 Log";
            begin
                if "NS11090 Chain W" = 1 then
                    xRec.Name := 'W';
                Log.Add('W x=' + xRec.Code + '/' + xRec.Name);
            end;
        }
    }

    trigger OnAfterInsert()
    var
        Log: Codeunit "NS11090 Log";
        Chain: Codeunit "NS11090 Chain";
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        case Log.Part(1) of
            'c':
                begin
                    case Log.Part(2) of
                        'setrange':
                            begin Rec.SetRange(Name, 'ZZ'); end;
                        'setfilter':
                            begin Rec.SetFilter(Name, 'A*|Z*'); end;
                        'fg2':
                            begin Rec.FilterGroup(2); Rec.SetRange(Name, 'ZZ'); end;
                        'fg2back':
                            begin Rec.FilterGroup(2); Rec.SetRange(Name, 'ZZ'); Rec.FilterGroup(0); end;
                        'setkey':
                            begin Rec.SetCurrentKey(Name); end;
                        'desc':
                            begin Rec.Ascending(false); end;
                        'setreset':
                            begin Rec.SetRange(Name, 'ZZ'); Rec.Reset(); end;
                        'setrecfilter':
                            begin Rec.SetRecFilter(); end;
                        'mark':
                            begin Rec.Mark(true); end;
                        'markedonly':
                            begin Rec.Mark(true); Rec.MarkedOnly(true); end;
                        'xsetrange':
                            begin xRec.SetRange(Name, 'Q'); end;
                        'xsetkey':
                            begin xRec.SetCurrentKey(Name); end;
                        'xsetrreset':
                            begin xRec.SetRange(Name, 'Q'); Rec.Reset(); end;
                    end;
                    S := 'AI';
                    C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                    S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                    C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                    S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                    Log.Add(S);
                    Validate("NS11090 Chain", 1);
                    S := 'AI-end';
                    C.Copy(xRec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                    S += ' x{' + xRec.Code + '/' + xRec.Name + '|' + xRec.GetFilters() + '|' + xRec.CurrentKey() + '|' + Format(xRec.Ascending()) + '|' + Format(xRec.FilterGroup()) + '|' + Format(xRec.HasFilter()) + '|' + Format(xRec.MarkedOnly()) + Format(xRec.Mark()) + '|' + xRec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                    C.Copy(Rec); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
                    S += ' r{' + Rec.Code + '/' + Rec.Name + '|' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending()) + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.HasFilter()) + '|' + Format(Rec.MarkedOnly()) + Format(Rec.Mark()) + '|' + Rec.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
                    Log.Add(S);
                end;
            'p':
                begin
                    Log.Add('AI x=' + xRec.Code + '/' + xRec.Name);
                    Validate("NS11090 Chain P", 1);
                end;
            'w':
                begin
                    Validate("NS11090 Chain W", 1);
                    Validate("NS11090 Chain W", 2);
                    Log.Add('AI-end x=' + xRec.Code + '/' + xRec.Name);
                    Chain.Read(Rec, 'AI');
                end;
        end;
    end;

    procedure ReadXRecM(): Text
    begin
        exit(xRec.Code + '/' + xRec.Name + '[' + xRec.GetFilters() + ']');
    end;
}

page 52174 "NS11090 Card"
{
    PageType = Card;
    SourceTable = Location;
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Name := 'DEF';
    end;
}

page 52175 "NS11090 Card Blank"
{
    PageType = Card;
    SourceTable = Location;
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
}
