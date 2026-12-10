// Review round 3, H2: a SaveValues request page in shapes A (the lower id has a request page only, the higher id changes the
// run), B (the lower id changes the run) and C (both have a request page only), the lower-id control on a base variable that no base control shows, closed by
// SaveAsXml; the next run reads the control. Corpus PR 1937 onprem ReportExtSaveValuesMixedMirror.al measures it (XA :397,
// XB :455, XC :513): the lower-id value is stored.
table 71300 "NRX SV Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 71301 "NRX SV Log"
{
    SingleInstance = true;
    var
        Buffer: Text;

    procedure Add(Entry: Text)
    begin
        Buffer += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Buffer;
        Buffer := '';
        exit(Result);
    end;
}

// A.
report 71302 "NRX SV SavedA"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX SV Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX SV Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71303 "NRX SV SavedA Lo" extends "NRX SV SavedA"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71304 "NRX SV SavedA Hi" extends "NRX SV SavedA"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

// C.
report 71305 "NRX SV SavedC"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX SV Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX SV Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71306 "NRX SV SavedC Lo" extends "NRX SV SavedC"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 71307 "NRX SV SavedC Hi" extends "NRX SV SavedC"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

// B (the lower id changes the run, the higher id has a request page only).
report 71308 "NRX SV SavedB"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX SV Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRX SV Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 71309 "NRX SV SavedB Lo" extends "NRX SV SavedB"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 71310 "NRX SV SavedB Hi" extends "NRX SV SavedB"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

codeunit 71311 "NRX SV Mixed Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX SV Log";
        ParametersFile: Text;
        DataFile: Text;
        Step: Integer;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Prepare()
    begin
        L.Take();
        ParametersFile := TemporaryPath() + 'nrx-sv-params.xml';
        DataFile := TemporaryPath() + 'nrx-sv-data.xml';
        if Exists(ParametersFile) then
            Erase(ParametersFile);
        if Exists(DataFile) then
            Erase(DataFile);
    end;

    [Test]
    [HandlerFunctions('SavedAHandler')]
    procedure SavedA_SaveAsXmlClose_NextRun()
    begin
        Prepare();
        Step := 1;
        Report.Run(Report::"NRX SV SavedA");
        Step := 2;
        Report.Run(Report::"NRX SV SavedA");
        Check('open lo=[];pre shared=kept;open lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SavedBHandler')]
    procedure SavedB_SaveAsXmlClose_NextRun()
    begin
        Prepare();
        Step := 1;
        Report.Run(Report::"NRX SV SavedB");
        Step := 2;
        Report.Run(Report::"NRX SV SavedB");
        Check('open lo=[];pre shared=kept;open lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SavedCHandler')]
    procedure SavedC_SaveAsXmlClose_NextRun()
    begin
        Prepare();
        Step := 1;
        Report.Run(Report::"NRX SV SavedC");
        Step := 2;
        Report.Run(Report::"NRX SV SavedC");
        Check('open lo=[];pre shared=kept;open lo=[kept];', L.Take());
    end;

    [RequestPageHandler]
    procedure SavedAHandler(var RP: TestRequestPage "NRX SV SavedA")
    begin
        L.Add('open lo=[' + RP.LoCtl.Value() + ']');
        if Step = 1 then begin
            RP.LoCtl.SetValue('kept');
            RP.SaveAsXml(ParametersFile, DataFile);
        end else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedBHandler(var RP: TestRequestPage "NRX SV SavedB")
    begin
        L.Add('open lo=[' + RP.LoCtl.Value() + ']');
        if Step = 1 then begin
            RP.LoCtl.SetValue('kept');
            RP.SaveAsXml(ParametersFile, DataFile);
        end else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedCHandler(var RP: TestRequestPage "NRX SV SavedC")
    begin
        L.Add('open lo=[' + RP.LoCtl.Value() + ']');
        if Step = 1 then begin
            RP.LoCtl.SetValue('kept');
            RP.SaveAsXml(ParametersFile, DataFile);
        end else
            RP.Cancel().Invoke();
    end;
}

