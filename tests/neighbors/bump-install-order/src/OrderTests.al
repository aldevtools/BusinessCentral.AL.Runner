codeunit 50910 "NIO Order Tests"
{
    Subtype = Test;

    [Test]
    procedure Names_ByCharacterCodes()
    var
        Log: Record "NIO Names";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'B2;Z;_x;a10;a9;b1;' then
            Error('order %1', Tags);
    end;

    [Test]
    procedure Trigger_AtItsName()
    var
        Log: Record "NIO Trigger";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'Aaron;trigger;Zebra;onLower;' then
            Error('order %1', Tags);
    end;

    [Test]
    procedure Database_TriggerAtItsName()
    var
        Log: Record "NIO Database";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'Aaron;trigger;ona;' then
            Error('order %1', Tags);
    end;

    [Test]
    procedure Spelled_TriggerOtherSpelling()
    var
        Log: Record "NIO Spelled";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'trigger;Zz;' then
            Error('order %1', Tags);
    end;

    [Test]
    procedure Ids_TwoCodeunitsById()
    var
        Log: Record "NIO Ids";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'Zzz;Aaa;' then
            Error('order %1', Tags);
    end;

    [Test]
    procedure Apart_TableOfOneRoutine()
    var
        Log: Record "NIO Apart A";
        Tags: Text;
    begin
        if Log.FindSet() then
            repeat
                Tags += Log.Tag + ';';
            until Log.Next() = 0;
        if Tags <> 'First;' then
            Error('order %1', Tags);
    end;

}
