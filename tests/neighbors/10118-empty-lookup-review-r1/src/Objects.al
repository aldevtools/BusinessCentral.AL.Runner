// Review round 1 of PR 10144 (al-runner issue 10118): the shapes the fix round serves from corpus PR 1873 (key order, filter
// groups -1 to 7, equal ends, the statement Worksheet and Card cells, Page.Run of an editable List) and corpus PR 1882
// (GetRecord and the caller's record after the test's Cancel), each next to a shape that keeps main's answer.

table 79600 "NR ELK Hdr"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NR ELK List";
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NR ELK Log";
            begin
                Log.Add('DT(' + Format("Doc Type") + ')');
            end;
        }
        field(3; "No."; Code[20])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NR ELK Log";
            begin
                Log.Add('V(' + "No." + ',x=' + xRec."No." + ')');
                Descr := 'V-' + "No.";
                if Log.FailNo() then
                    Error('NR ELK No. validate %1', "No.");
            end;
        }
        field(4; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(5; Descr; Text[30]) { DataClassification = SystemMetadata; }
        field(6; Note; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

table 79601 "NR ELK Rev"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NR ELK Rev List";
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NR ELK Log";
            begin
                Log.Add('DT(' + Format("Doc Type") + ')');
            end;
        }
        field(3; "No."; Code[20])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NR ELK Log";
            begin
                Log.Add('V(' + "No." + ',x=' + xRec."No." + ')');
                if Log.FailNo() then
                    Error('NR ELK Rev No. validate %1', "No.");
            end;
        }
        field(5; Descr; Text[30]) { DataClassification = SystemMetadata; }
        field(6; Note; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.", "Doc Type") { Clustered = true; }
    }
}

codeunit 79600 "NR ELK Log"
{
    SingleInstance = true;
    var
        Trace: Text;
        FailNoOn: Boolean;
        FailFrom: Integer;
        Calls: Integer;

    procedure Add(Line: Text)
    begin
        if Trace <> '' then
            Trace += ';';
        Trace += Line;
    end;

    procedure Take(): Text
    var
        T: Text;
    begin
        T := Trace;
        Trace := '';
        exit(T);
    end;

    procedure Reset()
    begin
        Trace := '';
        FailNoOn := false;
        FailFrom := 0;
        Calls := 0;
    end;

    procedure SetFailNo(On: Boolean)
    begin
        FailNoOn := On;
    end;

    // The validation fails from its N-th call on.
    procedure SetFailFrom(N: Integer)
    begin
        FailFrom := N;
    end;

    procedure FailNo(): Boolean
    begin
        Calls += 1;
        exit(FailNoOn or ((FailFrom > 0) and (Calls >= FailFrom)));
    end;
}

page 79600 "NR ELK List"
{
    PageType = List;
    SourceTable = "NR ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}

page 79601 "NR ELK Rev List"
{
    PageType = List;
    SourceTable = "NR ELK Rev";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}

page 79602 "NR ELK Ed List"
{
    PageType = List;
    SourceTable = "NR ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}

page 79603 "NR ELK Ws"
{
    PageType = Worksheet;
    SourceTable = "NR ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}

page 79604 "NR ELK Card"
{
    PageType = Card;
    SourceTable = "NR ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
                field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Note := 'N-' + Rec."No.";
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NR ELK Log";
}
