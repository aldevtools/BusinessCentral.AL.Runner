/// <summary>Pages that read the lines in descending order of the primary key. BC cells measure a List page and the part of a Card
/// the test opened; every other host, opening or filter is not measured and refused (issue 11998). The refused ones run last.</summary>
codeunit 50111 "ANS Other Order"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "ANS Row";
        Head: Record "ANS Head";
    begin
        Row.DeleteAll();
        Row.Put(10000, 'i', 'X');
        Head.DeleteAll();
        Head.Id := 1;
        Head.Insert();
        Commit();
    end;

    local procedure Stored(Expected: Text)
    var
        Row: Record "ANS Row";
        Found: Text;
    begin
        if Row.FindSet() then
            repeat
                Found += Format(Row."Line No.", 0, 9) + Row.Name + ' ';
            until Row.Next() = 0;
        if Found.TrimEnd() <> Expected then
            Error('Stored: %1, expected: %2', Found, Expected);
    end;

    [Test]
    procedure List_NewNew()
    var
        P: TestPage "ANS Desc List";
    begin
        Seed();
        P.OpenEdit();
        P.First();
        P.New();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 30000n');
    end;

    [Test]
    procedure CardPart_NewNew()
    var
        P: TestPage "ANS Desc Card";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 30000n');
    end;

    [Test]
    procedure Worksheet_New()
    var
        P: TestPage "ANS Desc Worksheet";
    begin
        Seed();
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n');
    end;

    [Test]
    procedure ListPart_New()
    var
        P: TestPage "ANS Desc Host List";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n');
    end;

    [Test]
    procedure DocumentPart_New()
    var
        P: TestPage "ANS Desc Document";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n');
    end;

    [Test]
    procedure List_FilterOfTheTest_New()
    var
        P: TestPage "ANS Desc List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter(Shown, 'X');
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n');
    end;

    [Test]
    procedure CardPart_FilterOfTheTest_New()
    var
        P: TestPage "ANS Desc Card";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.Filter.SetFilter(Shown, 'X');
        P.Lines.First();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n');
    end;

    [Test]
    [HandlerFunctions('DescCard')]
    procedure CardPart_RunModalStatement_New()
    var
        Head: Record "ANS Head";
    begin
        Seed();
        Head.FindFirst();
        Page.RunModal(Page::"ANS Desc Card", Head);
        Stored('10000i 20000n');
    end;

    [ModalPageHandler]
    procedure DescCard(var P: TestPage "ANS Desc Card")
    begin
        P.Lines.First();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.OK().Invoke();
    end;
}
