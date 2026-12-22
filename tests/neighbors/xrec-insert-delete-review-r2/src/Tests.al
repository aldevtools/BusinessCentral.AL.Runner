codeunit 50962 "NXR Calm_SubscriberWrite"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    procedure Calm_SubscriberWrite()
    var
        Row: Record "NXR Calm";
    begin
        // The extension declares no OnBeforeInsert: main's xRec in the table's OnInsert.
        Log.Reset('calmwrite');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
    end;
}

codeunit 50963 "NXR Partial_InsertTriggersOnly"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    procedure Partial_InsertTriggersOnly()
    var
        Row: Record "NXR Part";
    begin
        // The extension declares the insert triggers but no delete trigger: main's refusing xRec there.
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
    end;
}

codeunit 50964 "NXR Part2_CountFromSubscriber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    procedure Part2_CountInExtBefore_FromSubscriber()
    var
        Kick: Record "NXR Kick";
    begin
        // Insert(true) from a subscriber, and the extension's OnBeforeInsert runs Rec.Count(): part (2) does not measure it.
        Log.Reset('kick');
        Kick."Entry No." := 1;
        Kick.Insert(true);
    end;
}

codeunit 50965 "NXR Insert_AfterCopy"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    procedure Insert_AfterCopy()
    var
        Row: Record "NXR Full";
        Other: Record "NXR Full";
    begin
        // Record.Copy into the record before the call: no cell measures it.
        Log.Reset('');
        Other."Entry No." := 1;
        Other.Name := 'C';
        Row.Copy(Other);
        Row.Insert(true);
    end;
}

codeunit 50966 "NXR Insert_FromModalHandler"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Insert_FromModalHandler()
    begin
        // The platform calls the handler: the call does not stand in the test method or a procedure it called.
        Log.Reset('');
        Page.RunModal(Page::"NXR Page");
    end;

    [ModalPageHandler]
    procedure ModalHandler(var P: TestPage "NXR Page")
    var
        Row: Record "NXR Full";
    begin
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
    end;
}

codeunit 50967 "NXR Insert_FromConfirmHandler"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure Insert_FromConfirmHandler()
    begin
        Log.Reset('');
        if Confirm('Go?') then;
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    var
        Row: Record "NXR Full";
    begin
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Reply := true;
    end;
}

codeunit 50968 "NXR Dep_ExtensionInDependency"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Dep_ExtensionInDependency()
    var
        Row: Record "NXR Dep Row";
    begin
        // Table and extension in one non-Microsoft dependency app (issue 6924): corpus PR 1812 XRecSameDepTests.al cells SameA_*.
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Row.Delete(true);
    end;
}

codeunit 50969 "NXR Dep_TableInDependency"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Dep_TableInDependency()
    var
        Row: Record "NXR Dep Table";
    begin
        // Table in a dependency app, its extension in the app under test (XRecInsDelObjects.al 76384, issue 8986).
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Row.Delete(true);
    end;
}

tableextension 50970 "NXR Dep Table Ext" extends "NXR Dep Table"
{
    trigger OnBeforeInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnAfterInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnBeforeDelete()
    begin
        Seen := xRec.Name;
    end;

    trigger OnDelete()
    begin
        Seen := xRec.Name;
    end;

    trigger OnAfterDelete()
    begin
        Seen := xRec.Name;
    end;

    var
        Seen: Text;
}

codeunit 50971 "NXR Full_Measured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXR Log";

    [Test]
    procedure Full_Measured()
    var
        Row: Record "NXR Full";
    begin
        // The measured shape: all six triggers, the app under test, a test method.
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Row.Delete(true);
        if Log.Get() = '' then
            Error('no trigger ran');
    end;
}
