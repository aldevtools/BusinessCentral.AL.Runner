// The objects of "CNP Call More Test" (84859): the kinds of calls ClearSharedCodeunitCallKinds.al does not hold. An
// XmlPort import, OnLookup, OnAssistEdit, OnQueryClosePage, a page part and a procedure of a TestRunner codeunit.
// A trigger calls the library only when the test armed its name in "CNP Call Switch", once.

xmlport 84844 "CNP Call Import"
{
    Direction = Import;

    schema
    {
        textelement(root)
        {
            tableelement(Journal; "CNP Call Journal")
            {
                UseTemporary = true;

                fieldelement(No; Journal."No.") { }

                trigger OnAfterInitRecord()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('ImportOnAfterInitRecord') then
                        Library.PostPick();
                end;

                trigger OnBeforeInsertRecord()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('ImportOnBeforeInsert') then
                        Library.PostPick();
                end;
            }
        }
    }
}

page 84844 "CNP Call Extra Page"
{
    PageType = Card;
    SourceTable = "CNP Call Journal";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt)
            {
                ApplicationArea = All;

                trigger OnLookup(var Text: Text): Boolean
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageOnLookup') then
                        Library.PostPick();
                end;

                trigger OnAssistEdit()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageOnAssistEdit') then
                        Library.PostPick();
                end;
            }
            part(Lines; "CNP Call Part") { ApplicationArea = All; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnQueryClosePage') then
            Library.PostPick();
        exit(true);
    end;
}

page 84845 "CNP Call Part"
{
    PageType = ListPart;
    SourceTable = "CNP Call Journal";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PostPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PartOnAction') then
                        Library.PostPick();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PartOnOpenPage') then
            Library.PostPick();
    end;
}

codeunit 84861 "CNP Call Runner Unit"
{
    Subtype = TestRunner;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}
