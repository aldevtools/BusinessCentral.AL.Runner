// A write of a value the SQL column cannot hold, into a table whose OnModify trigger or event subscribers log through a
// codeunit with the shape of the corpus's shared trace ("SH Trace"), and through codeunits one fact away from it.

table 80800 "N1753 Trace Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}

codeunit 80801 "N1753 Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Entry: Record "N1753 Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Joined() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
    end;
}

codeunit 80802 "N1753 Trace Turned On"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Entry: Record "N1753 Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Joined() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
    end;
}

codeunit 80803 "N1753 Trace Per Instance"
{

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Entry: Record "N1753 Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Joined() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
    end;
}

codeunit 80804 "N1753 List Only"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Joined() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
    end;
}

table 80810 "N1753 Trigger Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dt; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "N1753 Trace";
    begin
        Log.Add('trigModify:' + Format(Dt, 0, 9));
    end;
}

table 80811 "N1753 Turned On Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dt; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "N1753 Trace Turned On";
    begin
        Log.Add('trigModify:' + Format(Dt, 0, 9));
    end;
}

table 80812 "N1753 Per Instance Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dt; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "N1753 Trace Per Instance";
    begin
        Log.Add('trigModify:' + Format(Dt, 0, 9));
    end;
}

table 80813 "N1753 List Only Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dt; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "N1753 List Only";
    begin
        Log.Add('trigModify:' + Format(Dt, 0, 9));
    end;
}

table 80814 "N1753 Sub Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Dt; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 80820 "N1753 Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"N1753 Sub Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure Before(var Rec: Record "N1753 Sub Row"; var xRec: Record "N1753 Sub Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "N1753 Trace";
    begin
        Log.Add('beforeModify');
    end;

    [EventSubscriber(ObjectType::Table, Database::"N1753 Sub Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure After(var Rec: Record "N1753 Sub Row"; var xRec: Record "N1753 Sub Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "N1753 Trace";
    begin
        Log.Add('afterModify');
    end;
}

codeunit 80830 "N1753 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TriggerLogsThroughTrace()
    var
        Row: Record "N1753 Trigger Row";
        Log: Codeunit "N1753 Trace";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Row.Dt := DMY2Date(15, 6, 1753);
        asserterror Row.Modify(true);
        if not Log.Joined().EndsWith('trigModify:1753-06-15;') then
            Error('log: %1', Log.Joined());
    end;

    [Test]
    procedure SubscribersLogThroughTrace()
    var
        Row: Record "N1753 Sub Row";
        Log: Codeunit "N1753 Trace";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Row.Dt := DMY2Date(15, 6, 1753);
        asserterror Row.Modify(true);
        if not Log.Joined().EndsWith('beforeModify;afterModify;') then
            Error('log: %1', Log.Joined());
    end;

    [Test]
    procedure PerInstanceTraceStaysRefused()
    var
        Row: Record "N1753 Per Instance Row";
        Log: Codeunit "N1753 Trace Per Instance";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Row.Dt := DMY2Date(15, 6, 1753);
        asserterror Row.Modify(true);
    end;

    [Test]
    procedure ListOnlyLogStaysRefused()
    var
        Row: Record "N1753 List Only Row";
        Log: Codeunit "N1753 List Only";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Row.Dt := DMY2Date(15, 6, 1753);
        asserterror Row.Modify(true);
        if not Log.Joined().EndsWith('trigModify:1753-06-15;') then
            Error('log: %1', Log.Joined());
    end;

    [Test]
    procedure TraceThatCanBeTurnedOnStaysRefused()
    var
        Row: Record "N1753 Turned On Row";
        Log: Codeunit "N1753 Trace Turned On";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Log.WriteTable(true);
        Row.Dt := DMY2Date(15, 6, 1753);
        asserterror Row.Modify(true);
        if not Log.Joined().EndsWith('trigModify:1753-06-15;') then
            Error('log: %1', Log.Joined());
    end;
}
