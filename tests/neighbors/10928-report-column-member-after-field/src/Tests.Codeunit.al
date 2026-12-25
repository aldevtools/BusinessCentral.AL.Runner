codeunit 50103 "RCM Tests"
{
    Subtype = Test;

    [Test]
    procedure DottedQualifier_MethodOnDecimal()
    begin
        Save(Report::"RCM Dotted");
    end;

    [Test]
    procedure UndottedQualifier_MethodOnDecimal()
    begin
        Save(Report::"RCM Undotted");
    end;

    local procedure Save(Id: Integer)
    var
        Row: Record "RCM Row";
        Sink: Codeunit "RCM Sink";
        Dataset: Text;
    begin
        Row.Id := 1;
        Row.Qty := 2.5;
        Row.Name := 'a';
        Row.Insert();
        Dataset := Sink.Run(Id);
        if StrPos(Dataset, '<Column name="QtyText">2.5</Column>') = 0 then
            Error('%1', Dataset);
    end;
}

codeunit 50104 "RCM Sink"
{
    procedure Run(Id: Integer): Text
    var
        Store: Record "RCM Store" temporary;
        Out: OutStream;
        InS: InStream;
        Line: Text;
        All: Text;
    begin
        Store.Data.CreateOutStream(Out);
        Report.SaveAs(Id, '', ReportFormat::Xml, Out);
        Store.Data.CreateInStream(InS);
        while not InS.EOS do begin
            InS.ReadText(Line);
            All += Line;
        end;
        exit(All);
    end;
}

table 50105 "RCM Store"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}
