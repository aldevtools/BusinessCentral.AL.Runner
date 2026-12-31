// Shapes the first review named: the converted name on the calls a text search did not find, each kind of non-ASCII
// character, and arguments that call a procedure.
controladdin "NB R1 Addin"
{
    procedure Ping(N: Integer);
}

page 77304 "NB R1 Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            usercontrol("NB-Ctl"; "NB R1 Addin") { }
            usercontrol("NB Ctl"; "NB R1 Addin") { }
            usercontrol("5N"; "NB R1 Addin") { }
            usercontrol("NB-Ⅻ"; "NB R1 Addin") { }
            usercontrol("NB-काु"; "NB R1 Addin") { }
            usercontrol("NB-𠀀"; "NB R1 Addin") { }
            usercontrol("٣-NB"; "NB R1 Addin") { }
            usercontrol("NB-²€–·½"; "NB R1 Addin") { }
            usercontrol("NB²"; "NB R1 Addin") { }
            usercontrol(Plain; "NB R1 Addin") { }
        }
    }

    var
        N: Integer;

    local procedure NextNo(): Integer
    begin
        N += 1;
        exit(N);
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;

    procedure Call(Which: Integer)
    begin
        case Which of
            1:
                currpage."NB Ctl".Ping(1);
            2:
                currpage."5N".Ping(1);
            3:
                CurrPage."NB-Ⅻ".Ping(1);
            4:
                CurrPage."NB-काु".Ping(1);
            5:
                CurrPage."NB-𠀀".Ping(1);
            6:
                CurrPage."٣-NB".Ping(1);
            7:
                CurrPage."NB-²€–·½".Ping(1);
            8:
                CurrPage."NB²".Ping(1);
            9:
                currpage."NB²".Ping(1);
            10:
                CurrPage."NB-Ctl".Ping(NextNo);
            11:
                CurrPage."NB-Ctl".Ping(NextNo());
            12:
                CurrPage.Plain.Ping(NextNo);
            13:
                CurrPage.Plain.Ping(NextNo());
            14:
                currpage.Plain.Ping(NextNo);
            15:
                CurrPage."NB Ctl".Ping(NextNo);
            16:
                CurrPage."NB Ctl".Ping(NextNo());
        end;
    end;
}

codeunit 77305 "NB R1 Tests"
{
    Subtype = Test;

    var
        P: Page "NB R1 Card";

    [Test]
    procedure LowerCurrPage_Spaced()
    begin
        Expect(1, 'NB_Ctl', 0);
    end;

    [Test]
    procedure LowerCurrPage_LeadingDigit()
    begin
        Expect(2, '_5N', 0);
    end;

    [Test]
    procedure LetterNumber()
    begin
        Expect(3, 'NBa45Ⅻ', 0);
    end;

    [Test]
    procedure CombiningMarks()
    begin
        Expect(4, 'NBa45काु', 0);
    end;

    [Test]
    procedure OutsideBasicPlane()
    begin
        Expect(5, 'NBa45a55360a56320', 0);
    end;

    [Test]
    procedure LeadingNonAsciiDigit()
    begin
        Expect(6, '_٣a45NB', 0);
    end;

    [Test]
    procedure SymbolsAndNumbers()
    begin
        Expect(7, 'NBa45a178a8364a8211a183a189', 0);
    end;

    [Test]
    procedure MainRoute_SuperscriptAsDeclared()
    begin
        Expect(8, 'NB²', 0);
    end;

    [Test]
    procedure LowerCurrPage_Superscript()
    begin
        Expect(9, 'NBa178', 0);
    end;

    [Test]
    procedure Hyphen_ProcedureNoParentheses()
    begin
        Expect(10, 'NBa45Ctl', 1);
    end;

    [Test]
    procedure Hyphen_ProcedureParentheses()
    begin
        Expect(11, 'NBa45Ctl', 1);
    end;

    [Test]
    procedure MainRoute_ProcedureNoParentheses()
    begin
        Expect(12, 'Plain', 0);
    end;

    [Test]
    procedure Plain_ProcedureParentheses()
    begin
        Expect(13, 'Plain', 1);
    end;

    [Test]
    procedure LowerCurrPage_ProcedureNoParentheses()
    begin
        Expect(14, 'Plain', 1);
    end;

    [Test]
    procedure MainRoute_SpacedProcedureNoParentheses()
    begin
        Expect(15, 'NB Ctl', 0);
    end;

    [Test]
    procedure Spaced_ProcedureParentheses()
    begin
        Expect(16, 'NB_Ctl', 1);
    end;

    local procedure Expect(Which: Integer; Control: Text; Evaluations: Integer)
    var
        Before: Integer;
    begin
        Before := P.Count();
        asserterror P.Call(Which);
        if GetLastErrorText() <> 'The control add-in on control ' + Control + ' on page NB R1 Card has not been instantiated.' then
            Error('text: %1', GetLastErrorText());
        if P.Count() - Before <> Evaluations then
            Error('evaluations: %1', P.Count() - Before);
    end;
}
