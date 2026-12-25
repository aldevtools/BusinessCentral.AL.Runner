table 78700 "NFL Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78701 "NFL Line"
{
    fields
    {
        field(1; "Head Code"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NFL Log";
                Other: Record "NFL Note";
            begin
                Log.Add('V(' + "Head Code" + ')');
                case Log.Mode() of
                    'error':
                        Error('The link value %1 is refused.', "Head Code");
                    'testfield':
                        TestField(Descr);
                    'nested':
                        Log.Raise();
                    'commit':
                        begin
                            Commit();
                            Error('The link value %1 is refused.', "Head Code");
                        end;
                    'write':
                        begin
                            Other.Init();
                            Other."No." := 1;
                            Other.Insert();
                            Error('The link value %1 is refused.', "Head Code");
                        end;
                end;
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78702 "NFL Note"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78703 "NFL Number Head"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78704 "NFL Number Line"
{
    fields
    {
        field(1; "Head No."; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NFL Log";
            begin
                Log.Add('V(' + Format("Head No.") + ')');
                if Log.Mode() = 'error' then
                    Error('The link value %1 is refused.', "Head No.");
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head No.", "Line No.") { Clustered = true; } }
}

table 78705 "NFL Related Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { TableRelation = "NFL Note Code"; }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78706 "NFL Note Code"
{
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78707 "NFL Heard Line"
{
    fields
    {
        field(1; "Head Code"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NFL Log";
            begin
                Log.Add('V(' + "Head Code" + ')');
                if Log.Mode() = 'error' then
                    Error('The link value %1 is refused.', "Head Code");
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78708 "NFL XRec Line"
{
    fields
    {
        field(1; "Head Code"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NFL Log";
            begin
                Log.Add('V(' + "Head Code" + ' x=' + xRec."Head Code" + ')');
                if Log.Mode() = 'error' then
                    Error('The link value %1 is refused.', "Head Code");
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

codeunit 78709 "NFL Heard Line Events"
{
    [EventSubscriber(ObjectType::Table, Database::"NFL Heard Line", 'OnBeforeValidateEvent', 'Head Code', false, false)]
    local procedure OnBeforeValidateHeadCode(var Rec: Record "NFL Heard Line")
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('E');
    end;
}

codeunit 78710 "NFL Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        How: Text;

    procedure Reset(NewMode: Text)
    begin
        Entries := '';
        How := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(How);
    end;

    procedure Raise()
    begin
        Error('The link value is refused.');
    end;

    procedure Add(Line: Text)
    begin
        if Entries <> '' then
            Entries += ' ';
        Entries += Line;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}
