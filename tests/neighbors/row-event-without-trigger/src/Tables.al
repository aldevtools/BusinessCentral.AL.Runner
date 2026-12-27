// Three rows A, B, C; the source table of the pages with a subscriber.
table 78700 "RE Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "RE Lookup";

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
        field(3; "Host No."; Code[10]) { }
        field(4; Qty; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// Two rows H1, H2; the source table of the hosts of a part and of the page with a lookup.
table 78701 "RE Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
        field(3; Ref; Code[10]) { TableRelation = "RE Row"; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The CaptionClass of Name writes a row when the guard, which reads a field of the row, is true. No test makes it true.
table 78702 "RE Caption Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { CaptionClass = CaptionText(); }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure CaptionText(): Text
    var
        Host: Record "RE Host";
    begin
        if "No." = 'Z' then begin
            Host."No." := 'Z';
            Host.Insert();
        end;
        exit('3,Name caption');
    end;
}

codeunit 78700 "RE Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries.TrimEnd(' ');
        Entries := '';
    end;
}
