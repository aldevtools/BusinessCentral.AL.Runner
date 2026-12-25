// Names that this change gives; main gives another one or refuses.
codeunit 50120 "QFNB Changed Tests"
{
    Subtype = Test;

    [Test]
    procedure Count()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Line Caption', Q.ColumnCaption(LineCount));
        Q.SetRange(LineCount, 1);
        AreEqual('Line Caption: 1', Q.GetFilters());
    end;

    [Test]
    procedure CountColumnCaption()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Line Caption', Q.ColumnCaption(LineCountCaption));
        Q.SetRange(LineCountCaption, 1);
        AreEqual('Line Caption: 1', Q.GetFilters());
    end;

    [Test]
    procedure CountFilterElement()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Line Caption', Q.ColumnCaption(CountElement));
        Q.SetRange(CountElement, 1);
        AreEqual('Line Caption: 1', Q.GetFilters());
    end;

    [Test]
    procedure Exist()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('timestamp', Q.ColumnCaption(HasLine));
        Q.SetRange(HasLine, true);
        AreEqual('timestamp: Yes', Q.GetFilters());
    end;

    [Test]
    procedure NegatedExist()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('timestamp', Q.ColumnCaption(NoLine));
        Q.SetRange(NoLine, true);
        AreEqual('timestamp: Yes', Q.GetFilters());
    end;

    [Test]
    procedure Sum()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('S Amount', Q.ColumnCaption(SumAmount));
        Q.SetRange(SumAmount, 1);
        AreEqual('S Amount: 1', Q.GetFilters());
    end;

    [Test]
    procedure SumReverseSign()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('S Amount', Q.ColumnCaption(SumReversed));
        Q.SetRange(SumReversed, 1);
        AreEqual('S Amount: 1', Q.GetFilters());
    end;

    [Test]
    procedure Lookup()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Text Caption', Q.ColumnCaption(LookupText));
        Q.SetRange(LookupText, 'X');
        AreEqual('Text Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure LookupArea3()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Area 3 Caption', Q.ColumnCaption(Area3));
        Q.SetRange(Area3, 'X');
        AreEqual('Area 3 Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure LookupOtherArea()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('S Area Other', Q.ColumnCaption(AreaOther));
        Q.SetRange(AreaOther, 'X');
        AreEqual('S Area Other: X', Q.GetFilters());
    end;

    [Test]
    procedure LookupNestedFlowField()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Nested Flow Caption', Q.ColumnCaption(Nested));
        Q.SetRange(Nested, 1);
        AreEqual('Nested Flow Caption: 1', Q.GetFilters());
    end;

    [Test]
    procedure MaxSystemField()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Created At', Q.ColumnCaption(Created));
    end;

    [Test]
    procedure LookupOtherAppModifiedCaption()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Changed Caption', Q.ColumnCaption(OtherApp));
        Q.SetRange(OtherApp, 'X');
        AreEqual('Changed Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure SumMethodCaption()
    var
        Q: Query "QFNB Method";
    begin
        AreEqual('SumFlowCaption', Q.ColumnCaption(SumFlowCaption));
        Q.SetRange(SumFlowCaption, 1);
        AreEqual('SumFlowCaption: 1', Q.GetFilters());
    end;

    [Test]
    procedure ExtensionFlowField()
    var
        Q: Query "QFNB Joined";
    begin
        AreEqual('Text Caption', Q.ColumnCaption(ExtensionText));
        Q.SetRange(ExtensionText, 'X');
        AreEqual('Text Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure InnerJoinedLookup()
    var
        Q: Query "QFNB Joined";
    begin
        AreEqual('Text Caption', Q.ColumnCaption(InnerText));
        Q.SetRange(InnerText, 'X');
        AreEqual('Text Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalArea3()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Area 3 Caption', Q.ColumnCaption(Area3));
        Q.SetRange(Area3, 'X');
        AreEqual('Area 3 Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalOtherArea()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('S Area Other', Q.ColumnCaption(AreaOther));
        Q.SetRange(AreaOther, 'X');
        AreEqual('S Area Other: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalExpression()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Expression Caption', Q.ColumnCaption(ByExpression));
        Q.SetRange(ByExpression, 'X');
        AreEqual('Expression Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalRowVersion()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('timestamp', Q.ColumnCaption(RowVersion));
        Q.SetRange(RowVersion, 1);
        AreEqual('timestamp: 1', Q.GetFilters());
    end;

    [Test]
    procedure TwoFlowFieldsOverOneTable()
    var
        Q: Query "QFNB Flow";
    begin
        Q.SetRange(LineCount, 1);
        Q.SetRange(LineCountCaption, 2);
        AreEqual('Line Caption: 1, Line Caption: 2', Q.GetFilters());
    end;

    [Test]
    procedure VarParameter()
    var
        Q: Query "QFNB Flow";
    begin
        Q.SetRange(LineCount, 1);
        AreEqual('Line Caption: 1', FiltersOf(Q));
    end;

    local procedure FiltersOf(var Q: Query "QFNB Flow"): Text
    begin
        exit(Q.GetFilters());
    end;

    [Test]
    procedure LookupGermanCaptionML()
    var
        Q: Query "QFNB Flow";
        Language: Integer;
        Caption: Text;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Caption := Q.ColumnCaption(TwoLanguages);
        GlobalLanguage(Language);
        AreEqual('German Caption', Caption);
    end;

    [Test]
    procedure NormalGermanCaptionML()
    var
        Q: Query "QFNB Normal";
        Language: Integer;
        Caption: Text;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Caption := Q.ColumnCaption(TwoLanguages);
        GlobalLanguage(Language);
        AreEqual('German Caption', Caption);
    end;

    [Test]
    procedure NormalGermanSystemField()
    var
        Q: Query "QFNB Normal";
        Language: Integer;
        Caption: Text;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Caption := Q.ColumnCaption(CreatedBy);
        GlobalLanguage(Language);
        AreEqual('Erstellt von', Caption);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
