codeunit 69981 "IP Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DirectCaller()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            exit;
        Error('Expected the blank member.');
    end;

    [Test]
    procedure LiteralAndBoolean()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := 1;
        Row.Visited := true;
        if Row."Target ID" in [1, 2] and Row.Visited then
            exit;
        Error('Expected the measured literal predicate.');
    end;
}
