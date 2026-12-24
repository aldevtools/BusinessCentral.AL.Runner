// BC Documentation: Error method; TestPage field SetValue
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-error-string-joker-method
// Scope: Error('') out of the table validation that a TestPage SetValue runs (al-runner issue 10010).
// Fixtures used: own tables, pages, page extension and subscribers in this file.
// Probe: written against observed behavior of BC 27.5, 28.5 and 29.0 (same results on all three).
// Facts: the SetValue ends quietly on a List, Card, Worksheet, Document, a ListPart in a Card or Document and a CardPart in a
//   Card, with or without an OnValidate trigger on the control, out of the field's OnValidate or an OnBefore/OnAfterValidateEvent
//   subscriber. The control's trigger does not run, the control shows the old value, the row keeps it, the last error has an
//   empty text and code NSValidateField:Dialog, and a later SetValue is stored.

table 97870 "EET Tog"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; DirectOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(3; DirectPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(4; AskOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('table');
                if not Confirm('Disable?', false) then
                    Error('');
            end;
        }
        field(5; AskPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('table');
                if not Confirm('Disable?', false) then
                    Error('');
            end;
        }
        field(6; BeforeOwn; Boolean)
        {
        }
        field(7; BeforePlain; Boolean)
        {
        }
        field(8; AfterOwn; Boolean)
        {
        }
        field(9; AfterPlain; Boolean)
        {
        }
        field(10; ExtOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(20; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 97871 "EET Head"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 97353 "EET Tog Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := Txt;
        Txt := '';
    end;
}

codeunit 97354 "EET Tog Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"EET Tog", 'OnBeforeValidateEvent', 'BeforeOwn', false, false)]
    local procedure OnBeforeOwn(var Rec: Record "EET Tog")
    var
        Log: Codeunit "EET Tog Log";
    begin
        Log.Add('sub BeforeOwn');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EET Tog", 'OnBeforeValidateEvent', 'BeforePlain', false, false)]
    local procedure OnBeforePlain(var Rec: Record "EET Tog")
    var
        Log: Codeunit "EET Tog Log";
    begin
        Log.Add('sub BeforePlain');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EET Tog", 'OnAfterValidateEvent', 'AfterOwn', false, false)]
    local procedure OnAfterOwn(var Rec: Record "EET Tog")
    var
        Log: Codeunit "EET Tog Log";
    begin
        Log.Add('sub AfterOwn');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EET Tog", 'OnAfterValidateEvent', 'AfterPlain', false, false)]
    local procedure OnAfterPlain(var Rec: Record "EET Tog")
    var
        Log: Codeunit "EET Tog Log";
    begin
        Log.Add('sub AfterPlain');
        Error('');
    end;

}
page 97970 "EET Tog List"
{
    PageType = List;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97971 "EET Tog Card"
{
    PageType = Card;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97972 "EET Tog Wksh"
{
    PageType = Worksheet;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97973 "EET Tog Doc"
{
    PageType = Document;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97974 "EET Tog ListPart"
{
    PageType = ListPart;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97975 "EET Tog CardPart"
{
    PageType = CardPart;
    SourceTable = "EET Tog";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(BeforeOwn; Rec.BeforeOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BeforePlain; Rec.BeforePlain)
                {
                    ApplicationArea = All;
                }
                field(AfterOwn; Rec.AfterOwn)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AfterPlain; Rec.AfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ExtOwn; Rec.ExtOwn)
                {
                    ApplicationArea = All;
                }
                field(ViaTrigger; Via)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "EET Tog Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(DirectPlain, false);
                        Log.Add('page after');
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Via: Boolean;
}

page 97976 "EET Card LP"
{
    PageType = Card;
    SourceTable = "EET Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EET Tog ListPart") { ApplicationArea = All; }
        }
    }
}

page 97977 "EET Doc LP"
{
    PageType = Document;
    SourceTable = "EET Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EET Tog ListPart") { ApplicationArea = All; }
        }
    }
}

page 97978 "EET Card CP"
{
    PageType = Card;
    SourceTable = "EET Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EET Tog CardPart") { ApplicationArea = All; }
        }
    }
}

pageextension 97970 "EET Tog List Ext" extends "EET Tog List"
{
    layout
    {
        modify(ExtOwn)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "EET Tog Log";
            begin
                Log.Add('ext');
            end;
        }
    }
}

codeunit 97355 "EET Tog Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "EET Tog Log";

    local procedure Seed()
    var
        Tog: Record "EET Tog";
        Head: Record "EET Head";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Tog.Init();
        Tog."Code" := 'F1';
        Tog.DirectOwn := true;
        Tog.DirectPlain := true;
        Tog.AskOwn := true;
        Tog.AskPlain := true;
        Tog.BeforeOwn := true;
        Tog.BeforePlain := true;
        Tog.AfterOwn := true;
        Tog.AfterPlain := true;
        Tog.ExtOwn := true;
        Tog.Insert();
        Head."Code" := 'H1';
        Head.Insert();
        Log.Take();
        ClearLastError();
    end;

    local procedure Stored(C: Code[20]): Text
    var
        Tog: Record "EET Tog";
    begin
        if not Tog.Get(C) then
            exit('absent');
        exit('direct=' + Format(Tog.DirectOwn) + Format(Tog.DirectPlain) + ' ask=' + Format(Tog.AskOwn) + ' before=' + Format(Tog.BeforeOwn) + Format(Tog.BeforePlain) +
            ' after=' + Format(Tog.AfterOwn) + Format(Tog.AfterPlain) + ' ext=' + Format(Tog.ExtOwn) + ' note=' + Tog.Note);
    end;

    [ConfirmHandler]
    procedure No(Question: Text[1024]; var Reply: Boolean)
    begin
        Log.Add('confirm');
        Reply := false;
    end;

    [Test]
    procedure List_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Card_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Card";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardListPart_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Card LP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectPlain.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_BeforePlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.BeforePlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.BeforePlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'sub BeforePlain;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_AfterPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.AfterPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.AfterPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'sub AfterPlain;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_ExtOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.ExtOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.ExtOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectPlain_NewRow()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.New();
        TP."Code".SetValue('N1');
        TP.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('stored N1', Stored('N1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'No');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=');
        Observer.Expect('stored N1', 'direct=NoNo ask=No before=NoNo after=NoNo ext=No note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_ViaTrigger_True()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.ViaTrigger.SetValue(true);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.ViaTrigger.Value());
        TP.Note.SetValue('later');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'page before;table;');
        Observer.Expect('control', 'No');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Card_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Card";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Wksh_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Wksh";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Wksh_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Wksh";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Doc";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Doc";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectPlain.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardListPart_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Card LP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectOwn.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocListPart_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Doc LP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectOwn.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure DocListPart_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Doc LP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectPlain.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardCardPart_DirectOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Card CP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectOwn.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardCardPart_DirectPlain()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Card CP";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.Lines.GoToRecord(Tog);
        TP.Lines.DirectPlain.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.Lines.DirectPlain.Value());
        TP.Lines.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('No')]
    procedure List_AskOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.AskOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.AskOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;confirm;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_BeforeOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.BeforeOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.BeforeOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'sub BeforeOwn;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_AfterOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.AfterOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.AfterOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'sub AfterOwn;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('No')]
    procedure Card_AskOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Card";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.AskOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.AskOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;confirm;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure Card_BeforeOwn()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog Card";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.BeforeOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.BeforeOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'sub BeforeOwn;');
        Observer.Expect('control', 'Yes');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectOwn_NewRow()
    var
        Tog: Record "EET Tog";
        TP: TestPage "EET Tog List";
    begin
        Seed();
        Tog.Get('F1');
        TP.OpenEdit();
        TP.GoToRecord(Tog);
        TP.New();
        TP."Code".SetValue('N1');
        TP.DirectOwn.SetValue(false);
        Observer.Observe('lastError', '[' + GetLastErrorText() + '] ' + GetLastErrorCode());
        Observer.Observe('log', Log.Take());
        Observer.Observe('control', TP.DirectOwn.Value());
        TP.Note.SetValue('later');
        Observer.Observe('later error', '[' + GetLastErrorText() + ']');
        TP.Close();
        Observer.Observe('stored F1', Stored('F1'));
        Observer.Observe('stored N1', Stored('N1'));
        Observer.Observe('after close log', Log.Take());
        Observer.Expect('lastError', '[] NSValidateField:Dialog');
        Observer.Expect('log', 'table;');
        Observer.Expect('control', 'No');
        Observer.Expect('later error', '[]');
        Observer.Expect('stored F1', 'direct=YesYes ask=Yes before=YesYes after=YesYes ext=Yes note=');
        Observer.Expect('stored N1', 'direct=NoNo ask=No before=NoNo after=NoNo ext=No note=later');
        Observer.Expect('after close log', '');
        Observer.Verify();
    end;

}
