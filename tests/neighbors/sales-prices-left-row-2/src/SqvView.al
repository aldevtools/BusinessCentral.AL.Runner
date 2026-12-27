// What BC keeps of a filter, key and direction that OnInit sets, per filter form, page type and open route
// (issue 11270; measured on BC 28.5, corpus PR 2568).
enum 50300 "NB SQV Enum"
{
    value(0; H) { }
    value(1; S) { }
}

table 50300 "NB SQV Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Grp; Code[10]) { }
        field(4; Txt; Text[30]) { }
        field(5; Num; Integer) { }
        field(6; Opt; Option) { OptionMembers = H,S,T; }
        field(7; En; Enum "NB SQV Enum") { }
        field(8; Bo; Boolean) { }
        field(9; Dt; Date) { }
        field(10; Dc; Decimal) { }
        field(11; Seq; Integer) { }
        field(12; "Flt Code"; Code[10]) { FieldClass = FlowFilter; }
        field(13; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB SQV Line" where(RowNo = field("No."), Kind = field("Flt Code")));
        }
        field(14; FGrp; Code[10])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NB SQV Line".Val where(RowNo = field("No."), Kind = const('X')));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(K2; Tag) { }
    }
}

table 50301 "NB SQV Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Form; Code[20]) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50302 "NB SQV Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; RowNo; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; Val; Code[10]) { }
    }

    keys
    {
        key(PK; RowNo, Kind) { Clustered = true; }
    }
}

codeunit 50303 "NB SQV Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Value: Text)
    begin
        if StrLen(Entries) < 1500 then
            Entries += Value + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Seed(Form: Code[20])
    var
        Row: Record "NB SQV Row";
        Line: Record "NB SQV Line";
        Cfg: Record "NB SQV Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Row.Init();
            Row."No." := I;
            Row.Tag := CopyStr(CopyStr('FEDCBA', I, 1), 1, 10);
            Row.Seq := I;
            if I = 1 then begin
                Row.Grp := 'H';
                Row.Txt := 'H';
                Row.Num := 1;
                Row.Opt := Row.Opt::H;
                Row.En := Row.En::H;
                Row.Bo := false;
                Row.Dt := DMY2Date(1, 1, 2020);
                Row.Dc := 1.5;
            end else begin
                Row.Grp := 'S';
                Row.Txt := 'S';
                Row.Num := 2;
                Row.Opt := Row.Opt::S;
                Row.En := Row.En::S;
                Row.Bo := true;
                Row.Dt := DMY2Date(2, 2, 2020);
                Row.Dc := 2.5;
            end;
            Row.Insert();
            Line.RowNo := I;
            Line.Kind := 'X';
            Line.Val := Row.Grp;
            Line.Insert();
            if I > 1 then begin
                Line.Kind := 'Y';
                Line.Insert();
            end;
        end;
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.Form := Form;
        Cfg.Insert();
    end;
}

page 50310 "NB SQV List"
{
    PageType = List;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50311 "NB SQV Card"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50312 "NB SQV Document"
{
    PageType = Document;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50313 "NB SQV Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50314 "NB SQV View"
{
    PageType = List;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = where(Seq = filter(1 .. 5));

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50315 "NB SQV Temp"
{
    PageType = List;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
        Row: Record "NB SQV Row";
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50316 "NB SQV LP Plain"
{
    PageType = ListPart;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('pO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('pC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50317 "NB SQV HostLink"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
            part(Lines; "NB SQV LP Plain") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('O:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('C:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50318 "NB SQV LP Init"
{
    PageType = ListPart;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('pO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('pC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50319 "NB SQV CP Init"
{
    PageType = CardPart;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQV Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'CODE':
                begin Rec.SetRange(Grp, 'S'); end;
            'TEXT':
                begin Rec.SetRange(Txt, 'S'); end;
            'INT':
                begin Rec.SetRange(Num, 2); end;
            'OPTION':
                begin Rec.SetRange(Opt, Rec.Opt::S); end;
            'ENUM':
                begin Rec.SetRange(En, Enum::"NB SQV Enum"::S); end;
            'BOOL':
                begin Rec.SetRange(Bo, true); end;
            'DATE':
                begin Rec.SetRange(Dt, DMY2Date(2, 2, 2020)); end;
            'DEC':
                begin Rec.SetRange(Dc, 2.5); end;
            'CODEFROMTO':
                begin Rec.SetRange(Grp, 'R', 'T'); end;
            'INTFROMTO':
                begin Rec.SetRange(Seq, 3, 4); end;
            'OR':
                begin Rec.SetFilter(Grp, 'S|X'); end;
            'NE':
                begin Rec.SetFilter(Grp, '<>S'); end;
            'STAR':
                begin Rec.SetFilter(Grp, 'S*'); end;
            'SETFILTERONE':
                begin Rec.SetFilter(Grp, '%1', 'S'); end;
            'PK':
                begin Rec.SetRange("No.", 3); end;
            'PKFROMTO':
                begin Rec.SetRange("No.", 2, 4); end;
            'TWOFIELDS':
                begin Rec.SetRange(Grp, 'S'); Rec.SetRange(Seq, 3, 4); end;
            'TWICE':
                begin Rec.SetRange(Seq, 3); Rec.SetRange(Seq, 4); end;
            'FLOWFILTER':
                begin Rec.SetRange("Flt Code", 'X'); end;
            'FLOWFILTERPLUS':
                begin Rec.SetRange("Flt Code", 'X'); Rec.SetRange(Grp, 'S'); end;
            'FLOWINT':
                begin Rec.SetRange(Cnt, 2); end;
            'FLOWCODE':
                begin Rec.SetRange(FGrp, 'S'); end;
            'SORTKEY':
                begin Rec.SetCurrentKey(Tag); end;
            'DESCENDING':
                begin Rec.Ascending(false); end;
            'KEYFILTER':
                begin Rec.SetCurrentKey(Tag); Rec.SetRange(Grp, 'S'); end;
            'DESCFILTER':
                begin Rec.Ascending(false); Rec.SetRange(Grp, 'S'); end;
            'MARKS':
                begin if Rec.Get(3) then Rec.Mark(true); if Rec.Get(4) then Rec.Mark(true); Rec.MarkedOnly(true); end;
            'RECFILTER':
                begin if Rec.Get(3) then Rec.SetRecFilter(); end;
            'GROUP2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); end;
            'GROUP2AND0':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 2, 5); Rec.FilterGroup(0); Rec.SetRange(Grp, 'S'); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('pO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('pC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50320 "NB SQV HostLP"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
            part(Lines; "NB SQV LP Init") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('hO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('hC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50321 "NB SQV HostCP"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
            part(Lines; "NB SQV CP Init") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('hO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('hC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50322 "NB SQV HostLPLink"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
            part(Lines; "NB SQV LP Init") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('hO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('hC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

page 50323 "NB SQV HostCPLink"
{
    PageType = Card;
    SourceTable = "NB SQV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cnt; Rec.Cnt) { ApplicationArea = All; }
            }
            part(Lines; "NB SQV CP Init") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQV Log";
        G0: Text;
        G2: Text;
    begin
        G0 := Rec.GetFilters() + '|V=' + Rec.GetView(false) + '|H=' + Format(Rec.HasFilter(), 0, 9) + '|K=' + Rec.CurrentKey() + '/' + Format(Rec.Ascending(), 0, 9) + '|M=' + Format(Rec.MarkedOnly(), 0, 9);
        Rec.FilterGroup(2);
        G2 := Rec.GetFilters();
        Rec.FilterGroup(0);
        Log.Add('hO:' + G0 + '|G2=' + G2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQV Log";
    begin
        Rec.CalcFields(Cnt);
        Log.Add('hC:' + Rec.Tag + ':' + Format(Rec.Cnt) + ':' + Rec.GetFilters());
    end;
}

codeunit 50304 "NB SQV Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQV Log";

    [Test]
    procedure SQ_V_F_none()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_code()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_text()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('TEXT');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_int()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('INT');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_option()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('OPTION');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_enum()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('ENUM');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_bool()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('BOOL');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_date()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('DATE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_dec()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('DEC');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_codefromto()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODEFROMTO');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_intfromto()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('INTFROMTO');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_or()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('OR');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_ne()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('NE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_star()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('STAR');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_setfilterone()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('SETFILTERONE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_pk()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('PK');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_pkfromto()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('PKFROMTO');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_twofields()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('TWOFIELDS');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_twice()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('TWICE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_flowfilter()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('FLOWFILTER');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_flowfilterplus()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('FLOWFILTERPLUS');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_flowint()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('FLOWINT');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_flowcode()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('FLOWCODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_sortkey()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('SORTKEY');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_descending()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('DESCENDING');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_keyfilter()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('KEYFILTER');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_descfilter()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('DESCFILTER');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_marks()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:Marked: Yes|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=true|G2=Marked: Yes;C:C:2:Marked: Yes;|at=C/2|last=C|rows=DC|log2=C::0:Marked: Yes;C:C:2:Marked: Yes;C:D:2:Marked: Yes;C:C:2:Marked: Yes;C::0:Marked: Yes;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_recfilter()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('RECFILTER');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:D:2:;|at=D/2|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_group2()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('GROUP2');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=Seq: 2..5;C:E:2:;|at=E/2|last=B|rows=EDCB|log2=C::0:;C:B:2:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_F_group2and0()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('GROUP2AND0');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=Seq: 2..5;C:E:2:;|at=E/2|last=B|rows=EDCB|log2=C::0:;C:B:2:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_card()
    var
        P: TestPage "NB SQV Card";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read2(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_document()
    var
        P: TestPage "NB SQV Document";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read3(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_worksheet()
    var
        P: TestPage "NB SQV Worksheet";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read4(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_view()
    var
        P: TestPage "NB SQV View";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read5(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=Seq: 1..5;C:F:1:;|at=F/1|last=B|rows=FEDCB|log2=C::0:;C:B:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_temp()
    var
        P: TestPage "NB SQV Temp";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read6(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:A:2:;|at=A/2|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_hostlink()
    var
        P: TestPage "NB SQV HostLink";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read7(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;pO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;pC:F:1:;|at=F/1|last=A|rows=FEDCBA|part=A/2|prows=A|log2=C:A:2:;pC:A:2:;C:F:1:;pC:F:1:;C:E:2:;pC:E:2:;C:D:2:;pC:D:2:;C:C:2:;pC:C:2:;C:B:2:;pC:B:2:;C:A:2:;pC:A:2:;pC::2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_listpart()
    var
        P: TestPage "NB SQV HostLP";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read8(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=hO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;pO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;hC:F:1:;pC:F:1:;|at=F/1|last=A|rows=FEDCBA|part=F/1|prows=FEDCBA|log2=hC:A:2:;hC:F:1:;hC:E:2:;hC:D:2:;hC:C:2:;hC:B:2:;hC:A:2:;pC:E:2:;pC:D:2:;pC:C:2:;pC:B:2:;pC:A:2:;pC::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_cardpart()
    var
        P: TestPage "NB SQV HostCP";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read9(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=hO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;pO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;hC:F:1:;pC:F:1:;|at=F/1|last=A|rows=FEDCBA|part=F/1|prows=FEDCBA|log2=hC:A:2:;hC:F:1:;hC:E:2:;hC:D:2:;hC:C:2:;hC:B:2:;hC:A:2:;pC:F:1:;pC:E:2:;pC:D:2:;pC:C:2:;pC:B:2:;pC:A:2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_listpartlink()
    var
        P: TestPage "NB SQV HostLPLink";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read10(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=hO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;pO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;hC:F:1:;pC:F:1:;|at=F/1|last=A|rows=FEDCBA|part=A/2|prows=A|log2=hC:A:2:;pC:A:2:;hC:F:1:;pC:F:1:;hC:E:2:;pC:E:2:;hC:D:2:;pC:D:2:;hC:C:2:;pC:C:2:;hC:B:2:;pC:B:2:;hC:A:2:;pC:A:2:;pC::2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_T_cardpartlink()
    var
        P: TestPage "NB SQV HostCPLink";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenEdit();
        Result := 'log=' + Log.Take();
        Result += '|' + Read11(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=hO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;pO:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;hC:F:1:;pC:F:1:;|at=F/1|last=A|rows=FEDCBA|part=A/2|prows=A|log2=hC:A:2:;pC:A:2:;hC:F:1:;pC:F:1:;hC:E:2:;pC:E:2:;hC:D:2:;pC:D:2:;hC:C:2:;pC:C:2:;hC:B:2:;pC:B:2:;hC:A:2:;pC:A:2:;pC:A:2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_R_openview()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenView();
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_R_opennew()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.OpenNew();
        Result := 'log=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C::0:;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_R_run()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQV List");
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:Grp: S|V=VERSION(1) SORTING(Field1) WHERE(Field3=1(S))|H=true|K=No./true|M=false|G2=;C:E:2:Grp: S;|at=E/2|last=A|rows=EDCBA|log2=C::0:Grp: S;C:A:2:Grp: S;C:E:2:Grp: S;C:D:2:Grp: S;C:C:2:Grp: S;C:B:2:Grp: S;C:A:2:Grp: S;C::0:Grp: S;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_R_runrec()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        Row.SetRange(Seq, 1, 5);
        P.Trap();
        Page.Run(Page::"NB SQV List", Row);
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:Seq: 1..5|V=VERSION(1) SORTING(Field1) WHERE(Field11=1(1..5))|H=true|K=No./true|M=false|G2=;C:F:1:Seq: 1..5;|at=F/1|last=B|rows=FEDCB|log2=C::0:Seq: 1..5;C:B:2:Seq: 1..5;C:F:1:Seq: 1..5;C:E:2:Seq: 1..5;C:D:2:Seq: 1..5;C:C:2:Seq: 1..5;C:B:2:Seq: 1..5;C::0:Seq: 1..5;');
        Np.Verify();
    end;

    [Test]
    procedure SQ_V_R_rununfiltered()
    var
        P: TestPage "NB SQV List";
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQV List", Row);
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P) + '|log2=' + Log.Take();
        P.Close();
        Np.Observe('at', Result);
        Np.Expect('at', 'log=O:|V=VERSION(1) SORTING(Field1)|H=false|K=No./true|M=false|G2=;C:F:1:;|at=F/1|last=A|rows=FEDCBA|log2=C::0:;C:A:2:;C:F:1:;C:E:2:;C:D:2:;C:C:2:;C:B:2:;C:A:2:;C::0:;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure SQ_V_R_runmodal()
    var
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        Page.RunModal(Page::"NB SQV List");
        Result := Log.Take();
        Np.Observe('at', Result);
        Np.Expect('at', 'C::0:Grp: S;C:A:2:Grp: S;C:E:2:Grp: S;C:D:2:Grp: S;C:C:2:Grp: S;C:B:2:Grp: S;C:A:2:Grp: S;C::0:Grp: S;log=O:Grp: S|V=VERSION(1) SORTING(Field1) WHERE(Field3=1(S))|H=true|K=No./true|M=false|G2=;C:E:2:Grp: S;|at=E/2|last=A|rows=EDCBA|log2=;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure SQ_V_R_runmodalrec()
    var
        Row: Record "NB SQV Row";
        Result: Text;
    begin
        Np.Discard();
        Log.Seed('CODE');
        Log.Take();
        Row.SetRange(Seq, 1, 5);
        Page.RunModal(Page::"NB SQV List", Row);
        Result := Log.Take();
        Np.Observe('at', Result);
        Np.Expect('at', 'C::0:Seq: 1..5;C:B:2:Seq: 1..5;C:F:1:Seq: 1..5;C:E:2:Seq: 1..5;C:D:2:Seq: 1..5;C:C:2:Seq: 1..5;C:B:2:Seq: 1..5;C::0:Seq: 1..5;log=O:Seq: 1..5|V=VERSION(1) SORTING(Field1) WHERE(Field11=1(1..5))|H=true|K=No./true|M=false|G2=;C:F:1:Seq: 1..5;|at=F/1|last=B|rows=FEDCB|log2=;');
        Np.Verify();
    end;

    [ModalPageHandler]
    procedure Modal(var P: TestPage "NB SQV List")
    var
        Result: Text;
    begin
        Result := 'log=' + Log.Take();
        Result += '|' + Read1(P);
        Log.Add(Result + '|log2=');
    end;

    local procedure Read1(var P: TestPage "NB SQV List") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read2(var P: TestPage "NB SQV Card") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read3(var P: TestPage "NB SQV Document") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read4(var P: TestPage "NB SQV Worksheet") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read5(var P: TestPage "NB SQV View") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read6(var P: TestPage "NB SQV Temp") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
    end;

    local procedure Read7(var P: TestPage "NB SQV HostLink") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
        I := 0;
        Result += '|part=' + P.Lines.Tag.Value() + '/' + P.Lines.Cnt.Value();
        if P.Lines.First() then begin
            Result += '|prows=' + P.Lines.Tag.Value();
            while (I < 8) and P.Lines.Next() do begin
                I += 1;
                Result += P.Lines.Tag.Value();
            end;
        end;
    end;

    local procedure Read8(var P: TestPage "NB SQV HostLP") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
        I := 0;
        Result += '|part=' + P.Lines.Tag.Value() + '/' + P.Lines.Cnt.Value();
        if P.Lines.First() then begin
            Result += '|prows=' + P.Lines.Tag.Value();
            while (I < 8) and P.Lines.Next() do begin
                I += 1;
                Result += P.Lines.Tag.Value();
            end;
        end;
    end;

    local procedure Read9(var P: TestPage "NB SQV HostCP") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
        I := 0;
        Result += '|part=' + P.Lines.Tag.Value() + '/' + P.Lines.Cnt.Value();
        if P.Lines.First() then begin
            Result += '|prows=' + P.Lines.Tag.Value();
            while (I < 8) and P.Lines.Next() do begin
                I += 1;
                Result += P.Lines.Tag.Value();
            end;
        end;
    end;

    local procedure Read10(var P: TestPage "NB SQV HostLPLink") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
        I := 0;
        Result += '|part=' + P.Lines.Tag.Value() + '/' + P.Lines.Cnt.Value();
        if P.Lines.First() then begin
            Result += '|prows=' + P.Lines.Tag.Value();
            while (I < 8) and P.Lines.Next() do begin
                I += 1;
                Result += P.Lines.Tag.Value();
            end;
        end;
    end;

    local procedure Read11(var P: TestPage "NB SQV HostCPLink") Result: Text
    var
        I: Integer;
    begin
        Result := 'at=' + P.Tag.Value() + '/' + P.Cnt.Value();
        if P.Last() then
            Result += '|last=' + P.Tag.Value();
        if P.First() then begin
            Result += '|rows=' + P.Tag.Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P.Tag.Value();
            end;
        end;
        I := 0;
        Result += '|part=' + P.Lines.Tag.Value() + '/' + P.Lines.Cnt.Value();
        if P.Lines.First() then begin
            Result += '|prows=' + P.Lines.Tag.Value();
            while (I < 8) and P.Lines.Next() do begin
                I += 1;
                Result += P.Lines.Tag.Value();
            end;
        end;
    end;
}
