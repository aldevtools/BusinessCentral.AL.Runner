// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-literals
// Scope: in-scope
// Fixtures used: Probe Observer (69160); objects of VerbatimLiteralObjects.al
// Verbatim text literals (@'...') in property and attribute positions (al-runner issue 10185): table and field Caption (with Locked,
// MaxLength, Comment), CaptionML, CaptionClass, OptionCaption, InitValue, enum value Caption, page and page field Caption, a page field
// with a literal source, a report column source and report label, TableRelation and CalcFormula const/filter values,
// DataItemTableView const, SetRange/SetFilter arguments, the event name and element name of [EventSubscriber], and [HandlerFunctions].
// In every position BC reads the text between the quotes (no @, no quotes) and binds subscribers and handlers by that name.
// Probe: standalone app on local BC 29.0, 28.5 and 27.5 (BC on Linux, the corpus CI setup); every literal asserted below is what
// those tiers produced. The corpus CI matrix confirms it.
// BC versions: 27, 28, 29
codeunit 78131 "LT VL Properties"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        HandlerHits: Text;

    [Test]
    procedure Caption_Table_And_Field_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT VL Caption Tab";
        L: Record "LT VL Locked Tab";
    begin
        Observer.Observe('table caption', R.TableCaption());
        Observer.Observe('locked table caption', L.TableCaption());
        Observer.Observe('field caption', R.FieldCaption(Pk));
        Observer.Observe('field caption locked', R.FieldCaption(CapLocked));
        Observer.Observe('field caption maxlength', R.FieldCaption(CapMax));
        Observer.Observe('field caption comment', R.FieldCaption(CapComment));
        Observer.Observe('field captionml', R.FieldCaption(CapMl));
        Observer.Observe('field captionclass', R.FieldCaption(CapClass));
        Observer.Observe('field tooltip caption', R.FieldCaption(Tip));
        Observer.Observe('field plain', R.FieldCaption(Plain));
        Observer.Expect('table caption', 'Tab');
        Observer.Expect('locked table caption', 'TabL');
        Observer.Expect('field caption', 'Cap');
        Observer.Expect('field caption locked', 'Cap2');
        Observer.Expect('field caption maxlength', 'ab');
        Observer.Expect('field caption comment', 'Cap4');
        Observer.Expect('field captionml', 'Ml');
        Observer.Expect('field captionclass', 'cc');
        Observer.Expect('field tooltip caption', 'TipCap');
        Observer.Expect('field plain', 'Plain Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Caption_RecordRef_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"LT VL Caption Tab");
        Observer.Observe('recref caption', RecRef.Caption());
        Observer.Observe('fieldref caption', RecRef.Field(1).Caption());
        Observer.Observe('fieldref caption maxlength', RecRef.Field(3).Caption());
        Observer.Observe('fieldref option caption', RecRef.Field(6).OptionCaption());
        RecRef.Close();
        RecRef.Open(Database::"LT VL Locked Tab");
        Observer.Observe('locked recref caption', RecRef.Caption());
        RecRef.Close();
        Observer.Expect('recref caption', 'Tab');
        Observer.Expect('fieldref caption', 'Cap');
        Observer.Expect('fieldref caption maxlength', 'ab');
        Observer.Expect('fieldref option caption', 'X,Y');
        Observer.Expect('locked recref caption', 'TabL');
        Observer.Verify();
    end;

    [Test]
    procedure OptionCaption_InitValue_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT VL Caption Tab";
    begin
        R.Init();
        Observer.Observe('init value', R.Init);
        R.Opt := R.Opt::B;
        Observer.Observe('option format', Format(R.Opt));
        R.Opt := R.Opt::A;
        Observer.Observe('option format a', Format(R.Opt));
        Observer.Expect('init value', 'iv');
        Observer.Expect('option format', 'Y');
        Observer.Expect('option format a', 'X');
        Observer.Verify();
    end;

    [Test]
    procedure EnumValue_Caption_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        E: Enum "LT VL Enum";
    begin
        E := E::A;
        Observer.Observe('enum a', Format(E));
        E := E::B;
        Observer.Observe('enum b locked', Format(E));
        Observer.Observe('enum names', Format(Enum::"LT VL Enum".Names().Get(1)));
        Observer.Expect('enum a', 'ev');
        Observer.Expect('enum b locked', 'ev2');
        Observer.Expect('enum names', 'A');
        Observer.Verify();
    end;

    [Test]
    procedure TableRelation_CalcFormula_Const_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT VL Caption Tab";
        Rel: Record "LT VL Rel Tab";
    begin
        Rel.DeleteAll();
        R.DeleteAll();
        Rel.Code := 'P';
        Rel.Kind := 'X';
        Rel.Insert();
        Rel.Code := 'Q';
        Rel.Kind := 'Y';
        Rel.Insert();
        Rel.Code := 'S';
        Rel.Kind := 'XS';
        Rel.Insert();
        Rel.Code := 'T';
        Rel.Kind := 'X';
        Rel.Insert();
        R.Pk := 1;
        R.Insert();
        Observer.Observe('relation const match', TryValidateRel(R, 'P'));
        Observer.Observe('relation const no match', TryValidateRel(R, 'Q'));
        Observer.Observe('relation filter match', TryValidateRelFilter(R, 'S'));
        Observer.Observe('relation filter no match', TryValidateRelFilter(R, 'Q'));
        R.CalcFields(CountX);
        Observer.Observe('flowfield count', Format(R.CountX));
        Rel.SetRange(Kind, @'X');
        Observer.Observe('setrange count', Format(Rel.Count()));
        Rel.SetFilter(Kind, @'X*');
        Observer.Observe('setfilter count', Format(Rel.Count()));
        Observer.Observe('setfilter getfilter', Rel.GetFilter(Kind));
        Observer.Expect('relation const match', 'ok P');
        Observer.Expect('relation const no match', 'error: The field Rel of table Tab contains a value (Q) that cannot be found in the related table (LT VL Rel Tab).');
        Observer.Expect('relation filter match', 'ok S');
        Observer.Expect('relation filter no match', 'error: The field RelFilter of table Tab contains a value (Q) that cannot be found in the related table (LT VL Rel Tab).');
        Observer.Expect('flowfield count', '2');
        Observer.Expect('setrange count', '2');
        Observer.Expect('setfilter count', '3');
        Observer.Expect('setfilter getfilter', 'X*');
        Observer.Verify();
    end;

    local procedure TryValidateRel(var R: Record "LT VL Caption Tab"; Value: Code[10]): Text
    begin
        ClearLastError();
        if TryRel(R, Value) then
            exit('ok ' + R.Rel);
        exit('error: ' + GetLastErrorText());
    end;

    local procedure TryValidateRelFilter(var R: Record "LT VL Caption Tab"; Value: Code[10]): Text
    begin
        ClearLastError();
        if TryRelFilter(R, Value) then
            exit('ok ' + R.RelFilter);
        exit('error: ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryRel(var R: Record "LT VL Caption Tab"; Value: Code[10])
    begin
        R.Validate(Rel, Value);
    end;

    [TryFunction]
    local procedure TryRelFilter(var R: Record "LT VL Caption Tab"; Value: Code[10])
    begin
        R.Validate(RelFilter, Value);
    end;

    [Test]
    procedure Page_Captions_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT VL Caption Tab";
        Card: TestPage "LT VL Card";
    begin
        R.DeleteAll();
        R.Pk := 5;
        R.Insert();
        Card.OpenView();
        Card.GoToRecord(R);
        Observer.Observe('page caption', Card.Caption());
        Observer.Observe('field control caption', Card.PkCtl.Caption());
        Observer.Observe('field control default caption', Card.CapCtl.Caption());
        Observer.Observe('literal source value', Card.Lit.Value());
        Observer.Observe('literal source caption', Card.Lit.Caption());
        Card.Close();
        Observer.Expect('page caption', 'pg - 5');
        Observer.Expect('field control caption', 'pf');
        Observer.Expect('field control default caption', 'Cap');
        Observer.Expect('literal source value', 'lit');
        Observer.Expect('literal source caption', 'LitCap');
        Observer.Verify();
    end;

    [Test]
    procedure Report_Column_And_Label_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Xml: Text;
        Line: Text;
        Rel: Record "LT VL Rel Tab";
    begin
        Rel.DeleteAll();
        Rel.Code := 'P';
        Rel.Kind := 'X';
        Rel.Insert();
        Rel.Code := 'Q';
        Rel.Kind := 'Y';
        Rel.Insert();
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"LT VL Report", '', ReportFormat::Xml, OutS);
        TempBlob.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Xml += Line;
        end;
        Observer.Observe('column value col', Format(Xml.Contains('>col<')));
        Observer.Observe('column value with at', Format(Xml.Contains('@''col')));
        Observer.Observe('label rl', Format(Xml.Contains('>rl<')));
        Observer.Observe('label with at', Format(Xml.Contains('@''rl')));
        Observer.Observe('dataitem view const row X', Format(Xml.Contains('>P<')));
        Observer.Observe('dataitem view const row Y', Format(Xml.Contains('>Q<')));
        Observer.Expect('column value col', 'Yes');
        Observer.Expect('column value with at', 'No');
        Observer.Expect('label rl', 'Yes');
        Observer.Expect('label with at', 'No');
        Observer.Expect('dataitem view const row X', 'Yes');
        Observer.Expect('dataitem view const row Y', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure EventSubscriber_Names_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        Pub: Codeunit "LT VL Pub";
        R: Record "LT VL Caption Tab";
        X: Text;
    begin
        Pub.OnFoo(X);
        Observer.Observe('event name subscriber', '[' + X + ']');
        R.Init();
        R.Validate(Sub, 3);
        Observer.Observe('element name subscriber', '[' + R.Log + ']');
        Observer.Expect('event name subscriber', '[hit;]');
        Observer.Expect('element name subscriber', '[sub hit]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions(@'VerbatimMessageHandler')]
    procedure HandlerFunctions_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        HandlerHits := '';
        Message(@'m1');
        Observer.Observe('handler hits', '[' + HandlerHits + ']');
        Observer.Expect('handler hits', '[m1;]');
        Observer.Verify();
    end;

    [MessageHandler]
    procedure VerbatimMessageHandler(Msg: Text[1024])
    begin
        HandlerHits += Msg + ';';
    end;
}
