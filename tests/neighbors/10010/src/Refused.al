// Neighbor rows no probe measured: each keeps main's answer.

page 50121 "EET Tog Dialog"
{
    PageType = StandardDialog;
    SourceTable = "EET Tog";

    layout
    {
        area(Content)
        {
            field(DirectPlain; Rec.DirectPlain) { ApplicationArea = All; }
        }
    }
}

page 50122 "EET List LP"
{
    PageType = List;
    SourceTable = "EET Head";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
            part(Lines; "EET Tog ListPart") { ApplicationArea = All; }
        }
    }
}

page 50123 "EET Doc CP"
{
    PageType = Document;
    SourceTable = "EET Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EET Tog CardPart") { ApplicationArea = All; }
        }
    }
}

page 50124 "OVN Ext Card"
{
    PageType = Card;
    SourceTable = "EET Tog";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                end;
            }
        }
    }
}

pageextension 50124 "OVN Ext Card Ext" extends "OVN Ext Card"
{
    layout
    {
        modify(Note)
        {
            trigger OnAfterValidate()
            begin
                Error('');
            end;
        }
    }
}

codeunit 50125 "OVN Extra Tests"
{
    Subtype = Test;

    local procedure SeedTog()
    var
        Tog: Record "EET Tog";
        Head: Record "EET Head";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Tog."Code" := 'F1';
        Tog.DirectPlain := true;
        Tog.Insert();
        Head."Code" := 'H1';
        Head.Insert();
    end;

    [Test]
    procedure Dialog_TableError()
    var
        Dialog: TestPage "EET Tog Dialog";
    begin
        SeedTog();
        Dialog.OpenEdit();
        Dialog.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure ListPartInList_TableError()
    var
        List: TestPage "EET List LP";
    begin
        SeedTog();
        List.OpenEdit();
        List.Lines.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure CardPartInDocument_TableError()
    var
        Doc: TestPage "EET Doc CP";
    begin
        SeedTog();
        Doc.OpenEdit();
        Doc.Lines.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure ExtensionModifyTriggerError()
    var
        Card: TestPage "OVN Ext Card";
    begin
        SeedTog();
        Card.OpenEdit();
        Card.Note.SetValue('x');
    end;
}
