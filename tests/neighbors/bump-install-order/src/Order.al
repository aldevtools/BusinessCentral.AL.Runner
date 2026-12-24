table 50900 "NIO Names"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50901 "NIO Trigger"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50902 "NIO Database"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50903 "NIO Spelled"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50904 "NIO Ids"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50905 "NIO Apart A"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 50906 "NIO Apart B"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 50900 "NIO Names Install"
{
    Subtype = Install;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure b1()
    begin
        Add('b1');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure B2()
    begin
        Add('B2');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure a9()
    begin
        Add('a9');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure _x()
    begin
        Add('_x');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure a10()
    begin
        Add('a10');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Z()
    begin
        Add('Z');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Names";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50901 "NIO Trigger Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        Add('trigger');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Zebra()
    begin
        Add('Zebra');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Aaron()
    begin
        Add('Aaron');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure onLower()
    begin
        Add('onLower');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Trigger";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50902 "NIO Database Install"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    begin
        Add('trigger');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerDatabase', '', false, false)]
    local procedure ona()
    begin
        Add('ona');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerDatabase', '', false, false)]
    local procedure Aaron()
    begin
        Add('Aaron');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Database";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50903 "NIO Spelled Install"
{
    Subtype = Install;

    trigger oninstallapppercompany()
    begin
        Add('trigger');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Zz()
    begin
        Add('Zz');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Spelled";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50905 "NIO Ids Second"
{
    Subtype = Install;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Aaa()
    begin
        Add('Aaa');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Ids";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50904 "NIO Ids First"
{
    Subtype = Install;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Zzz()
    begin
        Add('Zzz');
    end;

    local procedure Add(Tag: Text)
    var
        Log: Record "NIO Ids";
    begin
        Log.Tag := CopyStr(Tag, 1, MaxStrLen(Log.Tag));
        if Log.Insert() then;
    end;
}

codeunit 50906 "NIO Apart Install"
{
    Subtype = Install;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Second()
    begin
        AddB();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure First()
    begin
        AddA();
    end;

    local procedure AddA()
    var
        Log: Record "NIO Apart A";
    begin
        Log.Tag := 'First';
        if Log.Insert() then;
    end;

    local procedure AddB()
    var
        Log: Record "NIO Apart B";
    begin
        Log.Tag := 'Second';
        if Log.Insert() then;
    end;
}
