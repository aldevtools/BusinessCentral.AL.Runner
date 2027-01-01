// Which file gives a text when BC drops the file of the language: a second file of the language, else the file of the primary language,
// else the en-US file, else the source stands. And two units with one id: one without a `translate` attribute does not count.
// The Flemish tests are last: `main` refuses them, and a refused test flags the ones after it.
codeunit 52186 "TIB Order Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Swedish_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1053);
        A := R.FieldCaption(Repeated);
        Same('Repeated field 1', A);
    end;

    [Test]
    procedure Swedish_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1053);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field 1', A);
    end;

    [Test]
    procedure Norwegian_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1044);
        A := R.FieldCaption(Repeated);
        Same('Repeated field 2', A);
    end;

    [Test]
    procedure Norwegian_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1044);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field 2', A);
    end;

    [Test]
    procedure Finnish_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1035);
        A := R.FieldCaption(Repeated);
        Same('Repeated field 2', A);
    end;

    [Test]
    procedure Finnish_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1035);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field 2', A);
    end;

    [Test]
    procedure Czech_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1029);
        A := R.FieldCaption(Repeated);
        Same('Repeated field 1', A);
    end;

    [Test]
    procedure Czech_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1029);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field 1', A);
    end;

    [Test]
    procedure Russian_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1049);
        A := R.FieldCaption(Repeated);
        Same('Repeated field', A);
    end;

    [Test]
    procedure Russian_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1049);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field', A);
    end;

    [Test]
    procedure Polish_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(1045);
        A := R.FieldCaption(Repeated);
        Same('Repeated field', A);
    end;

    [Test]
    procedure Polish_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(1045);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field', A);
    end;

    [Test]
    procedure SwissItalian_RepeatedField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.FieldCaption(Repeated);
        Same('Repeated field P', A);
    end;

    [Test]
    procedure SwissItalian_RepeatedColumn()
    var
        Q: Query "TDF Repeated";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := Q.ColumnCaption(Repeated);
        Same('Repeated field P', A);
    end;

    [Test]
    procedure German_EnglishOnly_Same()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Same);
        Same('Same field', A);
    end;

    [Test]
    procedure German_EnglishOnly_Other()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Other);
        Same('Other field E', A);
    end;

    [Test]
    procedure German_EnglishOnly_Bare()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(Bare);
        Same('Bare field', A);
    end;

    [Test]
    procedure German_EnglishOnly_SameOption()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format(R."Same Option");
        Same('One', A);
    end;

    [Test]
    procedure German_EnglishOnly_OtherOption()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format(R."Other Option");
        Same('One E', A);
    end;

    [Test]
    procedure French_EnglishOnly_Same()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := R.FieldCaption(Same);
        Same('Same field', A);
    end;

    [Test]
    procedure French_EnglishOnly_Other()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := R.FieldCaption(Other);
        Same('Other field E', A);
    end;

    [Test]
    procedure French_EnglishOnly_Bare()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := R.FieldCaption(Bare);
        Same('Bare field', A);
    end;

    [Test]
    procedure French_EnglishOnly_SameOption()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := Format(R."Same Option");
        Same('One', A);
    end;

    [Test]
    procedure French_EnglishOnly_OtherOption()
    var
        R: Record "TDF Kept";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := Format(R."Other Option");
        Same('One E', A);
    end;

    [Test]
    procedure SwissItalian_SecondTable()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.TableCaption();
        Same('Second table P', A);
    end;

    [Test]
    procedure SwissItalian_SecondField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.FieldCaption("Text");
        Same('Second field P', A);
    end;

    [Test]
    procedure SwissItalian_PrimaryTable()
    var
        R: Record "TDF Primary";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.TableCaption();
        Same('Primary table P', A);
    end;

    [Test]
    procedure SwissItalian_PrimaryField()
    var
        R: Record "TDF Primary";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.FieldCaption("Text");
        Same('Primary field P', A);
    end;

    [Test]
    procedure SwissItalian_EnglishTable()
    var
        R: Record "TDF English";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.TableCaption();
        Same('English table E', A);
    end;

    [Test]
    procedure SwissItalian_EnglishField()
    var
        R: Record "TDF English";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.FieldCaption("Text");
        Same('English field E', A);
    end;

    [Test]
    procedure SwissItalian_GoneTable()
    var
        R: Record "TDF Gone";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.TableCaption();
        Same('Gone table', A);
    end;

    [Test]
    procedure SwissItalian_GoneField()
    var
        R: Record "TDF Gone";
        A: Text;
    begin
        GlobalLanguage(2064);
        A := R.FieldCaption("Text");
        Same('Gone field', A);
    end;

    [Test]
    procedure Flemish_SecondTable()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.TableCaption();
        Same('Second table S', A);
    end;

    [Test]
    procedure Flemish_SecondField()
    var
        R: Record "TDF Second";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.FieldCaption("Text");
        Same('Second field S', A);
    end;

    [Test]
    procedure Flemish_PrimaryTable()
    var
        R: Record "TDF Primary";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.TableCaption();
        Same('Primary table P', A);
    end;

    [Test]
    procedure Flemish_PrimaryField()
    var
        R: Record "TDF Primary";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.FieldCaption("Text");
        Same('Primary field P', A);
    end;

    [Test]
    procedure Flemish_EnglishTable()
    var
        R: Record "TDF English";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.TableCaption();
        Same('English table E', A);
    end;

    [Test]
    procedure Flemish_EnglishField()
    var
        R: Record "TDF English";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.FieldCaption("Text");
        Same('English field E', A);
    end;

    [Test]
    procedure Flemish_GoneTable()
    var
        R: Record "TDF Gone";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.TableCaption();
        Same('Gone table', A);
    end;

    [Test]
    procedure Flemish_GoneField()
    var
        R: Record "TDF Gone";
        A: Text;
    begin
        GlobalLanguage(2067);
        A := R.FieldCaption("Text");
        Same('Gone field', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
