// Shapes the second review named: a non-ASCII uppercase letter, letters outside the basic plane, and names whose first
// character is punctuation, a space, an underscore, a symbol, another number or a letter outside the basic plane; then
// one character of each other general category.
controladdin "NB R2 Addin"
{
    procedure Ping();
}

page 77310 "NB R2 Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            usercontrol("NB-Ø"; "NB R2 Addin") { }
            usercontrol("NB-𝐚𝐀"; "NB R2 Addin") { }
            usercontrol("-Ctl"; "NB R2 Addin") { }
            usercontrol(" Ctl"; "NB R2 Addin") { }
            usercontrol("_Ctl-"; "NB R2 Addin") { }
            usercontrol("€Ctl"; "NB R2 Addin") { }
            usercontrol("²Ctl"; "NB R2 Addin") { }
            usercontrol("𝐀Ctl"; "NB R2 Addin") { }
            usercontrol("‿Ctl"; "NB R2 Addin") { }
            usercontrol("̇Ctl"; "NB R2 Addin") { }
            usercontrol("NB-ǅʰ⃝（»©　"; "NB R2 Addin") { }
        }
    }

    procedure Call(Which: Integer)
    begin
        case Which of
            1:
                CurrPage."NB-Ø".Ping();
            2:
                CurrPage."NB-𝐚𝐀".Ping();
            3:
                CurrPage."-Ctl".Ping();
            4:
                currpage." Ctl".Ping();
            5:
                CurrPage."_Ctl-".Ping();
            6:
                CurrPage."€Ctl".Ping();
            7:
                currpage."²Ctl".Ping();
            8:
                currpage."𝐀Ctl".Ping();
            9:
                CurrPage."‿Ctl".Ping();
            10:
                currpage."̇Ctl".Ping();
            11:
                CurrPage."NB-ǅʰ⃝（»©　".Ping();
        end;
    end;
}

codeunit 77311 "NB R2 Tests"
{
    Subtype = Test;

    [Test]
    procedure UppercaseNonAscii()
    begin
        Expect(1, 'NBa45Ø');
    end;

    [Test]
    procedure LettersOutsideBasicPlane()
    begin
        Expect(2, 'NBa45a55349a56346a55349a56320');
    end;

    [Test]
    procedure FirstPunctuation()
    begin
        Expect(3, 'a45Ctl');
    end;

    [Test]
    procedure FirstSpace()
    begin
        Expect(4, '_Ctl');
    end;

    [Test]
    procedure FirstUnderscore()
    begin
        Expect(5, '_Ctla45');
    end;

    [Test]
    procedure FirstSymbol()
    begin
        Expect(6, 'a8364Ctl');
    end;

    [Test]
    procedure FirstOtherNumber()
    begin
        Expect(7, 'a178Ctl');
    end;

    [Test]
    procedure FirstOutsideBasicPlane()
    begin
        Expect(8, 'a55349a56320Ctl');
    end;

    [Test]
    procedure FirstConnector()
    begin
        Expect(9, '_‿Ctl');
    end;

    [Test]
    procedure FirstMark()
    begin
        Expect(10, '_̇Ctl');
    end;

    [Test]
    procedure OtherCategories()
    begin
        Expect(11, 'NBa45ǅʰa8413a65288a187a169a12288');
    end;

    local procedure Expect(Which: Integer; Control: Text)
    var
        P: Page "NB R2 Card";
    begin
        asserterror P.Call(Which);
        if GetLastErrorText() <> 'The control add-in on control ' + Control + ' on page NB R2 Card has not been instantiated.' then
            Error('call %1 text [%2]', Which, GetLastErrorText());
    end;
}
