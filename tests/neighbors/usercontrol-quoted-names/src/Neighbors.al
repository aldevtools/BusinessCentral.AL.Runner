controladdin "NB UQN Addin"
{
    procedure Ping();
}

page 77300 "NB UQN Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            usercontrol("NB-Ctl"; "NB UQN Addin") { }
            usercontrol("NB Ctl"; "NB UQN Addin") { }
            usercontrol("5N (x) ""q"" é"; "NB UQN Addin") { }
            // U+0378, an unassigned code point: no cell measures its conversion.
            usercontrol("NB-͸"; "NB UQN Addin") { }
            usercontrol(Plain; "NB UQN Addin") { }
        }
    }

    procedure Hyphen(Reach: Boolean)
    begin
        if Reach then
            CurrPage."NB-Ctl".Ping();
    end;

    procedure HyphenOtherCase()
    begin
        CurrPage."nb-ctl".Ping();
    end;

    procedure Spaced()
    begin
        CurrPage."NB Ctl".Ping();
    end;

    procedure Mixed()
    begin
        CurrPage."5N (x) ""q"" é".Ping();
    end;

    procedure Unmeasured(Reach: Boolean)
    begin
        if Reach then
            CurrPage."NB-͸".Ping();
    end;

    procedure LowerCaseCurrPage()
    begin
        currpage.plain.Ping();
    end;
}

pageextension 77301 "NB UQN Card Ext" extends "NB UQN Card"
{
    layout
    {
        addlast(Content)
        {
            usercontrol("NB.Ext"; "NB UQN Addin") { }
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(ExtAct)
            {
                trigger OnAction()
                begin
                    CurrPage."NB.Ext".Ping();
                end;
            }
        }
    }
}

page 77302 "NB UQN Captioned"
{
    Caption = 'Something';

    layout
    {
        area(Content)
        {
            usercontrol("NB-Ctl"; "NB UQN Addin") { }
        }
    }

    procedure CallIt()
    begin
        CurrPage."NB-Ctl".Ping();
    end;
}

codeunit 77303 "NB UQN Tests"
{
    Subtype = Test;

    [Test]
    procedure Spaced_Reached()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.Spaced();
        Check('NB Ctl');
    end;

    [Test]
    procedure Hyphen_Reached()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.Hyphen(true);
        Check('NBa45Ctl');
    end;

    [Test]
    procedure Hyphen_NotReached()
    var
        P: Page "NB UQN Card";
    begin
        P.Hyphen(false);
    end;

    [Test]
    procedure Hyphen_OtherCase()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.HyphenOtherCase();
        Check('NBa45Ctl');
    end;

    [Test]
    procedure Mixed_Reached()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.Mixed();
        Check('_5N_a40xa41__q__é');
    end;

    [Test]
    procedure Unmeasured_NotReached()
    var
        P: Page "NB UQN Card";
    begin
        P.Unmeasured(false);
    end;

    [Test]
    procedure LowerCaseCurrPage_Reached()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.LowerCaseCurrPage();
        Check('Plain');
    end;

    [Test]
    procedure Extension_Reached()
    var
        TP: TestPage "NB UQN Card";
    begin
        TP.OpenView();
        asserterror TP.ExtAct.Invoke();
        if StrPos(GetLastErrorText(), 'on control NBa46Ext on page') = 0 then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure Unmeasured_Reached()
    var
        P: Page "NB UQN Card";
    begin
        asserterror P.Unmeasured(true);
    end;

    [Test]
    procedure Captioned_Reached()
    var
        P: Page "NB UQN Captioned";
    begin
        asserterror P.CallIt();
    end;

    local procedure Check(Control: Text)
    begin
        if GetLastErrorText() <> 'The control add-in on control ' + Control + ' on page NB UQN Card has not been instantiated.' then
            Error('text: %1', GetLastErrorText());
    end;
}
