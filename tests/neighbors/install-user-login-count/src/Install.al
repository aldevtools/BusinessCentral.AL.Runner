table 50100 "LT NC Result"
{
    DataPerCompany = false;
    fields
    {
        field(1; Shape; Code[50]) { }
        field(2; Answer; Text[250]) { }
    }
}
table 50101 "LT NC Per Company"
{
    fields { field(1; K; Code[10]) { } }
}
table 50102 "LT NC Captioned"
{
    Caption = 'Captioned';
    fields { field(1; K; Code[10]) { } }
}
codeunit 50101 "LT NC BlankCountUserLogin"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKCOUNTUSERLOGIN';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        if U.Count() = 0 then;
    end;
}
codeunit 50102 "LT NC S50102"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKCOUNTRECORDREFUSERLOGIN';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        Ref: RecordRef;
    begin
        Ref.Open(9008);
        if Ref.Count() = 0 then;
    end;
}
codeunit 50103 "LT NC BlankCountAppTable"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKCOUNTAPPTABLE';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        P: Record "LT NC Per Company";
    begin
        if P.Count() = 0 then;
    end;
}
codeunit 50104 "LT NC S50104"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKISEMPTYUSERLOGIN';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        if U.IsEmpty() then;
    end;
}
codeunit 50105 "LT NC BlankGetUserLogin"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKGETUSERLOGIN';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        if U.Get(UserSecurityId()) then;
    end;
}
codeunit 50106 "LT NC BlankTemporaryCount"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'BLANKTEMPORARYCOUNT';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login" temporary;
    begin
        if U.Count() <> 0 then Error('rows');
    end;
}
codeunit 50107 "LT NC NamedIsEmpty"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDISEMPTY';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if not U.IsEmpty() then Error('rows');
    end;
}
codeunit 50108 "LT NC NamedCount"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDCOUNT';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.Count() <> 0 then Error('rows');
    end;
}
codeunit 50109 "LT NC NamedCountFiltered"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDCOUNTFILTERED';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        U.SetRange("User SID", UserSecurityId());
        if U.Count() <> 0 then Error('rows');
    end;
}
codeunit 50110 "LT NC NamedFindFirst"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDFINDFIRST';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.FindFirst() then Error('rows');
    end;
}
codeunit 50111 "LT NC NamedFindEquals"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDFINDEQUALS';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.Find('=') then Error('rows');
    end;
}
codeunit 50112 "LT NC S50112"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDOPENRECORDREFCOUNT';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        Ref: RecordRef;
    begin
        Ref.Open(9008, false, 'My Company');
        if Ref.Count() <> 0 then Error('rows');
    end;
}
codeunit 50113 "LT NC NamedGet"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDGET';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.Get(UserSecurityId()) then Error('rows');
    end;
}
codeunit 50114 "LT NC NamedFindSet"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDFINDSET';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.FindSet() then Error('rows');
    end;
}
codeunit 50115 "LT NC NamedFindFirstChar"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDFINDFIRSTCHAR';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        U: Record "User Login";
    begin
        U.ChangeCompany('My Company');
        if U.Find('-') then Error('rows');
    end;
}
codeunit 50116 "LT NC NamedAppTableIsEmpty"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDAPPTABLEISEMPTY';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        P: Record "LT NC Per Company";
    begin
        P.ChangeCompany('My Company');
        if not P.IsEmpty() then Error('rows');
    end;
}
codeunit 50117 "LT NC S50117"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        R: Record "LT NC Result";
    begin
        R.Shape := 'NAMEDCAPTIONTABLECOUNT';
        if Run() then
            R.Answer := 'ok'
        else
            R.Answer := CopyStr(GetLastErrorText(), 1, MaxStrLen(R.Answer));
        R.Insert();
    end;

    [TryFunction]
    local procedure Run()
    var
        P: Record "LT NC Captioned";
    begin
        P.ChangeCompany('My Company');
        if P.Count() <> 0 then Error('rows');
    end;
}
codeunit 50140 "LT NC Company Count"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        R: Record "LT NC Result";
        U: Record "User Login";
    begin
        R.Shape := 'COMPANYCOUNT';
        if U.Count() >= 0 then
            R.Answer := 'ok';
        if R.Insert() then;
    end;
}
