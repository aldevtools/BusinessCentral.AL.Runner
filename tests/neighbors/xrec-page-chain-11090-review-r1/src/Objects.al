codeunit 52140 "NR11090 Log"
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

    procedure Kind(): Text
    begin
        exit(Mode.Split(':').Get(1));
    end;

    procedure Use(): Text
    begin
        if Mode.Contains(':') then
            exit(Mode.Split(':').Get(2));
    end;
}

codeunit 52141 "NR11090 Chain"
{
    procedure Read(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('cu rp=' + Loc.ReadXRecM());
    end;

    procedure Two(var Loc: Record Location)
    var
        Chain2: Codeunit "NR11090 Chain 2";
    begin
        Chain2.Read(Loc);
    end;

    procedure ViaLocal(var Loc: Record Location)
    begin
        Inner(Loc);
    end;

    local procedure Inner(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('local rp=' + Loc.ReadXRecM());
    end;

    procedure Three(var Loc: Record Location)
    var
        Chain2: Codeunit "NR11090 Chain 2";
    begin
        Chain2.Mid(Loc);
    end;

    procedure ActThenRead(var Loc: Record Location; Act: Text)
    var
        Log: Codeunit "NR11090 Log";
    begin
        case Act of
            'modify':
                Loc.Modify();
            'get':
                Loc.Get(Loc.Code);
            'init':
                Loc.Init();
            'setrange':
                Loc.SetRange(Name, 'ZZ');
            'assign':
                Loc.Name := 'ASG';
        end;
        Log.Add('cu-act rp=' + Loc.ReadXRecM() + ' r=' + Loc.Code + '|' + Loc.Name + ' rf=[' + Loc.GetFilters() + ']');
    end;

    procedure NoRead(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('noread ' + Loc.NoXRec());
    end;
}

codeunit 52142 "NR11090 Chain 2"
{
    procedure Read(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('cu2 rp=' + Loc.ReadXRecM());
    end;

    procedure Mid(var Loc: Record Location)
    begin
        Inner(Loc);
    end;

    local procedure Inner(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('cu2 local rp=' + Loc.ReadXRecM());
    end;
}

interface "NR11090 IChain"
{
    procedure Read(var Loc: Record Location);
}

codeunit 52146 "NR11090 Chain Impl" implements "NR11090 IChain"
{
    procedure Read(var Loc: Record Location)
    var
        Log: Codeunit "NR11090 Log";
    begin
        Log.Add('iface rp=' + Loc.ReadXRecM());
    end;
}

codeunit 52143 "NR11090 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Location, 'OnBeforeValidateEvent', 'NR11090 Chain S', false, false)]
    local procedure BeforeS(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR11090 Log";
    begin
        if Log.Kind() = 'v' then
            Log.Add('SB x=' + xRec.Code + '|' + xRec.Name + '|' + Format(xRec."Name 2" = '') + ' r=' + Rec.Code + '|' + Rec.Name);
    end;

    [EventSubscriber(ObjectType::Table, Database::Location, 'OnAfterValidateEvent', 'NR11090 Chain S', false, false)]
    local procedure AfterS(var Rec: Record Location; var xRec: Record Location; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR11090 Log";
    begin
        if Log.Kind() = 'v' then
            Log.Add('SA x=' + xRec.Code + '|' + xRec.Name + '|' + Format(xRec."Name 2" = '') + ' r=' + Rec.Code + '|' + Rec.Name);
    end;
}

tableextension 52144 "NR11090 Location Ext" extends Location
{
    fields
    {
        field(52140; "NR11090 Chain"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NR11090 Log";
                Chain: Codeunit "NR11090 Chain";
                Old: Record Location;
            begin
                case Log.Use() of
                    'read':
                        Log.Add('V x=' + ShowX());
                    'copy':
                        begin
                            Old := xRec;
                            Log.Add('V copy=' + Old.Code + '|' + Old.Name + '|' + Format(Old."Name 2" = '') + ' f=[' + Old.GetFilters() + ']');
                        end;
                    'write':
                        begin
                            xRec.Name := 'W';
                            Log.Add('V xw=' + ShowX() + ' r=' + Show());
                        end;
                    'getfilters':
                        Log.Add('V xf=[' + xRec.GetFilters() + ']');
                    'getposition':
                        Log.Add('V xp=' + xRec.GetPosition());
                    'find':
                        Log.Add('V find=' + Format(xRec.Find('=')) + ' x=' + ShowX());
                    'setrange':
                        begin
                            xRec.SetRange(Name, 'Q');
                            Log.Add('V xf=[' + xRec.GetFilters() + '] rf=[' + Rec.GetFilters() + ']');
                        end;
                    'init':
                        begin
                            xRec.Init();
                            Log.Add('V xinit=' + ShowX());
                        end;
                    'assignx':
                        begin
                            Old.Code := 'O';
                            Old.Name := 'OTHER';
                            xRec := Old;
                            Log.Add('V xassign=' + ShowX());
                        end;
                end;
                if Log.Kind() = 'vc' then
                    Chain.Read(Rec);
            end;
        }
        field(52141; "NR11090 Chain X"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NR11090 Log";
            begin
                Log.Add('VX r=' + Show() + ' x=' + ShowX() + ' rf=[' + Rec.GetFilters() + ']');
            end;
        }
        field(52142; "NR11090 Chain H"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Chain: Codeunit "NR11090 Chain";
            begin
                Chain.Three(Rec);
            end;
        }
        field(52143; "NR11090 Chain N"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NR11090 Log";
            begin
                Log.Add('N r=' + Show());
            end;
        }
        field(52144; "NR11090 Chain S"; Integer)
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            var
                Log: Codeunit "NR11090 Log";
            begin
                Log.Add('S r=' + Show());
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('BI');
    end;

    trigger OnInsert()
    begin
        LogTrigger('I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('AI');
        Step();
        LogTrigger('AI-end');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('BD');
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('AD');
        Step();
        LogTrigger('AD-end');
    end;

    local procedure Step()
    var
        Log: Codeunit "NR11090 Log";
        Chain: Codeunit "NR11090 Chain";
        Impl: Codeunit "NR11090 Chain Impl";
        IChain: Interface "NR11090 IChain";
    begin
        case Log.Kind() of
            'v', 'vc':
                if Log.Use() = 'sub' then
                    Validate("NR11090 Chain S", 1)
                else
                    Validate("NR11090 Chain", 1);
            't':
                begin
                    Act(Log.Use());
                    Chain.Read(Rec);
                end;
            'tv':
                begin
                    Act(Log.Use());
                    Validate("NR11090 Chain X", 1);
                end;
            'c':
                Chain.ActThenRead(Rec, Log.Use());
            'h':
                case Log.Use() of
                    '1':
                        Chain.Read(Rec);
                    '2':
                        Chain.Two(Rec);
                    'local':
                        Chain.ViaLocal(Rec);
                    '3':
                        Chain.Three(Rec);
                    'iface':
                        begin
                            IChain := Impl;
                            IChain.Read(Rec);
                        end;
                end;
            'hv':
                Validate("NR11090 Chain H", 1);
            'm':
                case Log.Use() of
                    'val':
                        Validate("NR11090 Chain N", 1);
                    'proc':
                        Chain.NoRead(Rec);
                    'sub':
                        Validate("NR11090 Chain S", 1);
                end;
        end;
    end;

    local procedure Act(What: Text)
    begin
        case What of
            'modify':
                Rec.Modify();
            'get':
                Rec.Get(Rec.Code);
            'init':
                Rec.Init();
            'setrange':
                Rec.SetRange(Name, 'ZZ');
            'assign':
                Rec.Name := 'ASG';
        end;
    end;

    local procedure Show(): Text
    begin
        exit(Code + '|' + "Name" + '|' + Format("Name 2" = ''));
    end;

    local procedure ShowX(): Text
    begin
        exit(xRec.Code + '|' + xRec."Name" + '|' + Format(xRec."Name 2" = ''));
    end;

    procedure ReadXRecM(): Text
    begin
        exit(xRec.Code + '|' + xRec."Name" + '|' + Format(xRec."Name 2" = ''));
    end;

    procedure NoXRec(): Text
    begin
        exit(Rec.Code);
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "NR11090 Log";
    begin
        if (Log.Kind() <> 'm') and (Tag in ['AI', 'AI-end', 'AD', 'AD-end']) then
            Log.Add(Tag + ' r=' + Show() + ' x=' + ShowX());
    end;
}

page 52145 "NR11090 Card"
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
