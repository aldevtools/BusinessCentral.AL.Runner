// The hub's one login leaves a JsonToken taken out of a JSON tree that the same holder keeps: a cell reached both as a
// child of the tree and as a value of its own (al-vm login_image/json.rs defers it, so main's answer stays).
table 52800 "NT Login Row" { DataClassification = SystemMetadata; fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } } keys { key(PK; "Entry No.") { Clustered = true; } } }

codeunit 52801 "NT Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "NT Login Row";
        Holder: Codeunit "NT Holder";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Init();
        Row.Insert();
        Holder.Fill();
    end;
}

codeunit 52802 "NT Holder"
{
    SingleInstance = true;

    var
        Obj: JsonObject;
        Tok: JsonToken;

    procedure Fill()
    var
        Arr: JsonArray;
    begin
        Arr.Add('x');
        Obj.Add('arr', Arr);
        Obj.Get('arr', Tok);
    end;

    procedure AddThroughToken(V: Text)
    begin
        Tok.AsArray().Add(V);
    end;

    procedure Text() T: Text
    begin
        Obj.WriteTo(T);
    end;
}

codeunit 52803 "NT Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

codeunit 52810 "NT T1 Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure T1_TokenAddsToHeldTree()
    var
        Holder: Codeunit "NT Holder";
        Assert: Codeunit "NT Assert";
    begin
        Holder.AddThroughToken('y');
        Assert.Equal('{"arr":["x","y"]}', Holder.Text(), 'tree after an add through the held token');
        Commit();
    end;
}

codeunit 52811 "NT T2 Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure T2_TokenStillInTree()
    var
        Holder: Codeunit "NT Holder";
        Assert: Codeunit "NT Assert";
        Before: Text;
    begin
        Before := Holder.Text();
        Holder.AddThroughToken('z');
        Assert.Equal(CopyStr(Before, 1, StrLen(Before) - 2) + ',"z"]}', Holder.Text(), 'token adds to the tree it came from');
    end;
}
