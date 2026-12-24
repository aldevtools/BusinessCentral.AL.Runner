// The links on "Object ID" over the same CDS row take no subtype: clean. A codeunit with the lowest id, so it runs before
// any step main refuses.
codeunit 50918 "NCS Clean Link Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Driver: Record "NCS Driver";
    begin
        Driver.DeleteAll();
        Driver."No." := 7;
        Driver."Table ID" := Database::"NCS Cds Thing";
        Driver."Subtype Text" := 'CRM';
        Driver.Insert();
    end;

    local procedure IsSeven(Value: Text)
    begin
        if Value <> '7' then
            Error('row %1', Value);
    end;

    [Test]
    procedure Clean_ReportDataItemLinkOnId()
    begin
        Seed();
        Report.Run(Report::"NCS Id Link Report");
    end;

    [Test]
    procedure Clean_SubPageLinkOnId()
    var
        Host: TestPage "NCS Part Host Id";
    begin
        Seed();
        Host.OpenView();
        IsSeven(Host.Lines.No.Value());
    end;

    [Test]
    procedure Clean_RunPageLinkOnId()
    var
        Host: TestPage "NCS Part Host Id";
        List: TestPage "NCS Driver Run List";
    begin
        Seed();
        Host.OpenView();
        List.Trap();
        Host.RunById.Invoke();
        IsSeven(List.No.Value());
    end;
}

// A link takes the parent's value out of its buffer and filters on it: each is flagged.
codeunit 50922 "NCS Link Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Driver: Record "NCS Driver";
    begin
        Driver.DeleteAll();
        Driver."No." := 7;
        Driver."Table ID" := Database::"NCS Cds Thing";
        Driver."Subtype Text" := 'CRM';
        Driver.Insert();
    end;

    local procedure IsSeven(Value: Text)
    begin
        if Value <> '7' then
            Error('row %1', Value);
    end;

    [Test]
    procedure Link_ReportDataItemLink()
    begin
        Seed();
        Report.Run(Report::"NCS Link Report");
    end;

    [Test]
    procedure Link_SubPageLinkField()
    var
        Host: TestPage "NCS Part Host Field";
    begin
        Seed();
        Host.OpenView();
        IsSeven(Host.Lines.No.Value());
    end;

    [Test]
    procedure Link_SubPageLinkFilter()
    var
        Host: TestPage "NCS Part Host Filter";
    begin
        Seed();
        Host.OpenView();
        IsSeven(Host.Lines.No.Value());
    end;

    [Test]
    procedure Link_RunPageLinkField()
    var
        Host: TestPage "NCS Part Host Id";
        List: TestPage "NCS Driver Run List";
    begin
        Seed();
        Host.OpenView();
        List.Trap();
        Host.RunByField.Invoke();
        IsSeven(List.No.Value());
    end;

    [Test]
    procedure Link_RunPageLinkFilter()
    var
        Host: TestPage "NCS Part Host Id";
        List: TestPage "NCS Driver Run List";
    begin
        Seed();
        Host.OpenView();
        List.Trap();
        Host.RunByFilter.Invoke();
        IsSeven(List.No.Value());
    end;

    [Test]
    procedure Link_XmlPortExport()
    var
        Buffer: Record "NCS Link Buffer" temporary;
        Out: OutStream;
        Stm: InStream;
        Line: Text;
        All: Text;
    begin
        Seed();
        Buffer.Content.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"NCS Link Port", Out);
        Buffer.Content.CreateInStream(Stm);
        while not Stm.EOS() do begin
            Stm.ReadText(Line);
            All += Line;
        end;
        if StrPos(All, '<No>7</No>') = 0 then
            Error('export %1', All);
    end;

    // The same kind of take with no filter: a lookup's picked value goes into the host field.
    [Test]
    [HandlerFunctions('PickCds')]
    procedure Link_LookupPickedValue()
    var
        Driver: Record "NCS Driver";
        Picker: TestPage "NCS Pick Page";
    begin
        Seed();
        Picker.OpenEdit();
        Picker.Picked.Lookup();
        Picker.Close();
        Driver.Get(7);
        if Driver."Subtype Code" <> 'CRM' then
            Error('picked %1', Driver."Subtype Code");
    end;

    [ModalPageHandler]
    procedure PickCds(var Subtypes: TestPage "NCS Subtype Page")
    var
        Obj: Record AllObjWithCaption;
    begin
        Subtypes.Filter.SetFilter("Object Type", Format(Obj."Object Type"::Table));
        Subtypes.Filter.SetFilter("Object ID", Format(Database::"NCS Cds Thing", 0, 9));
        Subtypes.First();
        Subtypes.OK().Invoke();
    end;
}
