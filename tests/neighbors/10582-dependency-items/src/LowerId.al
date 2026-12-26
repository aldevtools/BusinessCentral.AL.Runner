// Two report extensions that share no data item; the one of this app has the lower object id.
reportextension 50873 "NB Two Items Other" extends "NB Two Items"
{
    dataset
    {
        add(ItemTwo) { column(ColB; "No." + 51) { } }
        modify(ItemTwo)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('other'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50874 "NB Two Fields Other" extends "NB Two Fields"
{
    dataset
    {
        add(ItemTwo) { column(ColB; "No." + 51) { } }
        modify(ItemTwo)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('other'); end;
        }
    }

    requestpage
    {
        layout { addlast(Content) { field(FieldB; FieldB) { } } }
    }

    var
        Trace: Codeunit "NB Trace";
        FieldB: Integer;
}

codeunit 50887 "NB Lower Id"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "NB Trace";

    [Test]
    procedure SaveById_ColumnsAndTriggersOnTwoBaseItems()
    var
        Buffer: Record "NB Row" temporary;
        Input: InStream;
        Out: OutStream;
        Line: Text;
        Xml: Text;
    begin
        Start();
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NB Two Items", '', ReportFormat::Xml, Out);
        if Trace.Read() <> 'own|other' then
            Error(Trace.Read());
        Buffer.Data.CreateInStream(Input, TextEncoding::UTF8);
        while not Input.EOS() do begin
            Input.ReadText(Line);
            Xml += Line;
        end;
        if not (Xml.Contains('<Column name="ColA">42</Column>') and Xml.Contains('<Column name="ColB">53</Column>')) then
            Error(Xml);
    end;

    [Test]
    [HandlerFunctions('PressOk')]
    procedure Refuses_RunRequestPage_FieldsOfBothExtensions()
    var
        Xml: Text;
    begin
        // The returned text lists the fields in an order: that order is not measured.
        Start();
        Xml := Report.RunRequestPage(Report::"NB Two Fields");
        Error(Xml);
    end;

    [RequestPageHandler]
    procedure PressOk(var Page: TestRequestPage "NB Two Fields")
    begin
        Page.FieldA.SetValue(1);
        Page.FieldB.SetValue(2);
        Page.OK().Invoke();
    end;

    local procedure Start()
    var
        Row: Record "NB Row";
    begin
        Trace.Restart();
        Row.DeleteAll();
        Row.Kind := 'ROOT';
        Row."No." := 1;
        Row.Insert();
        Row.Kind := 'NEST';
        Row."No." := 2;
        Row.Insert();
        Commit();
    end;
}
