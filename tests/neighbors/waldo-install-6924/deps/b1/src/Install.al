table 69251 "SI Trial Row1"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69261 "SI Trial B1 Install1"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row1";
    begin
        St1.Peek();
        Events.Raise1();
        Row."Code" := 'ROW1';
        if Row.Insert() then;
    end;
}

table 69252 "SI Trial Row2"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69262 "SI Trial B1 Install2"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row2";
    begin
        
        Events.Raise2();
        Row."Code" := 'ROW2';
        if Row.Insert() then;
    end;
}

table 69253 "SI Trial Row3"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69263 "SI Trial B1 Install3"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row3";
    begin
        St3.Memo();
        Events.Raise3();
        Row."Code" := 'ROW3';
        if Row.Insert() then;
    end;
}

table 69254 "SI Trial Row4"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69264 "SI Trial B1 Install4"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row4";
    begin
        
        Events.Raise4();
        Row."Code" := 'ROW4';
        if Row.Insert() then;
    end;
}

table 69255 "SI Trial Row5"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69265 "SI Trial B1 Install5"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row5";
    begin
        
        Events.Raise5();
        Row."Code" := 'ROW5';
        if Row.Insert() then;
    end;
}

table 69256 "SI Trial Row6"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69266 "SI Trial B1 Install6"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row6";
    begin
        
        Events.Raise6();
        Row."Code" := 'ROW6';
        if Row.Insert() then;
    end;
}

table 69257 "SI Trial Row7"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69267 "SI Trial B1 Install7"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row7";
    begin
        
        Events.Raise7();
        Row."Code" := 'ROW7';
        if Row.Insert() then;
    end;
}

table 69258 "SI Trial Row8"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69268 "SI Trial B1 Install8"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row8";
    begin
        
        Events.Raise8();
        Row."Code" := 'ROW8';
        if Row.Insert() then;
    end;
}

table 69259 "SI Trial Row9"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69269 "SI Trial B1 Install9"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        St1: Codeunit "SI Trial St1";
        St3: Codeunit "SI Trial St3";
        St9: Codeunit "SI Trial St9";
        Row: Record "SI Trial Row9";
    begin
        St9.Peek();
        Events.Raise9();
        Row."Code" := 'ROW9';
        if Row.Insert() then;
    end;
}


table 69280 "SI Trial Row10"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; LastError; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69290 "SI Trial B1 Install10"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        Row: Record "SI Trial Row10";
    begin
        ClearLastError();
        Events.Raise10();
        Row."Code" := 'ROW10';
        Row.LastError := CopyStr(GetLastErrorText(), 1, MaxStrLen(Row.LastError));
        if Row.Insert() then;
    end;
}

table 69281 "SI Trial Row11"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Drawn; Integer) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 69291 "SI Trial B1 Install11"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Events: Codeunit "SI Trial Events";
        Row: Record "SI Trial Row11";
    begin
        Randomize(1);
        Events.Raise11();
        Row."Code" := 'ROW11';
        Row.Drawn := Random(100);
        if Row.Insert() then;
    end;
}
