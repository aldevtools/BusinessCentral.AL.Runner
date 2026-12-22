// The shapes the head refuses and no cell of corpus PR 2487 measures. One codeunit each, with a spacer test: a refused
// test leaves the lowered permissions set, and the test runner's trigger of the next test meets it.
table 78906 "NL Ext Base"
{
    Permissions = tabledata "NL Row" = rimd;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 78907 "NL Ext Trigger" extends "NL Ext Base"
{
    trigger OnBeforeInsert()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 7;
        Row.Insert();
    end;
}

page 78918 "NL Page Caller"
{
    PageType = Card;
    SourceTable = "NL Other";
    Permissions = tabledata "NL Row" = rimd;

    trigger OnOpenPage()
    begin
        Outer();
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    local procedure Outer()
    begin
        Inner();
    end;

    local procedure Inner()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

xmlport 78919 "NL Port"
{
    Permissions = tabledata "NL Row" = rimd;
    schema
    {
        textelement(Root) { }
    }

    [InherentPermissions(PermissionObjectType::TableData, Database::"NL Row", 'i')]
    procedure InsertI()
    var
        Row: Record "NL Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;
}

codeunit 78921 "NL Truncater"
{
    procedure TruncateNoRow()
    var
        Row: Record "NL Row";
    begin
        Row.SetRange(Id, 999);
        Row.Truncate();
    end;
}

permissionset 78909 "NL Exec No Target"
{
    Assignable = true;
    Permissions = codeunit "NL Steps" = X, codeunit "NL Caller" = X, codeunit "NL Execute Tests" = X, tabledata "NL Row" = R;
}

permissionset 78910 "NL Ext Set"
{
    Assignable = true;
    Permissions = tabledata "NL Ext Base" = RIMD;
}

codeunit 78931 "NL Page Caller Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Insert_LetterOnPageCaller()
    var
        Steps: Codeunit "NL Steps";
        P: TestPage "NL Page Caller";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror
        begin
            P.OpenView();
            Error('NL ok');
        end;
        Error(Steps.Done());
    end;

    [Test]
    procedure Spacer()
    begin
    end;
}

codeunit 78932 "NL Port Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Insert_LetterOnXmlPort()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL None');
        asserterror Op();
        Error(Steps.Done());
    end;

    local procedure Op()
    var
        Port: XmlPort "NL Port";
    begin
        Port.InsertI();
        Error('NL ok');
    end;

    [Test]
    procedure Spacer()
    begin
    end;
}

codeunit 78933 "NL Ext Trigger Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Insert_InTableExtensionTrigger()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetOnly('NL Ext Set');
        asserterror Op();
        Error(Steps.Done());
    end;

    local procedure Op()
    var
        Base: Record "NL Ext Base";
    begin
        Base.Id := 1;
        Base.Insert(true);
        Error('NL ok');
    end;

    [Test]
    procedure Spacer()
    begin
    end;
}

codeunit 78934 "NL Truncate Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Truncate_NoRow_Denied()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Commit();
        Steps.SetOnly('NL R');
        asserterror Op();
        Error(Steps.Done());
    end;

    local procedure Op()
    var
        T: Codeunit "NL Truncater";
    begin
        T.TruncateNoRow();
        Error('NL ok');
    end;

    [Test]
    procedure Spacer()
    begin
    end;
}

codeunit 78935 "NL Execute Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Execute_LowerX_NoGrant()
    var
        Steps: Codeunit "NL Steps";
    begin
        Steps.Seed();
        Steps.SetBare('NL Exec No Target');
        asserterror Op();
        Error(Steps.Done());
    end;

    local procedure Op()
    var
        C: Codeunit "NL Caller";
    begin
        C.Call();
        Error('NL ok');
    end;

    [Test]
    procedure Spacer()
    begin
    end;
}
