// Review round 1 of the Option text pull request: every shape the review named, and each new gate of the fix, keeps main's
// result, clean. Each test reports its result through Error('R=...'). Row.Opt holds Closed (captions ' ,Open Cap,Closed Cap').
codeunit 130424 "NOTR Readers"
{
    Subtype = Test;

    var
        Helper: Codeunit "NOTR Helper";
        G: Variant;

    [Test]
    procedure IsTransactionType_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', V.IsTransactionType());
    end;

    [Test]
    procedure IsDataClassificationType_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', V.IsDataClassificationType());
    end;

    [Test]
    procedure IsSecurityFiltering_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', V.IsSecurityFiltering());
    end;

    [Test]
    procedure Variant_Language1031_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
        R: Text;
    begin
        Row.Opt := Row.Opt::Closed;
        GlobalLanguage(1031);
        V := Row.Opt;
        R := Format(V);
        GlobalLanguage(1033);
        Error('R=%1', R);
    end;

    [Test]
    procedure Variant_LanguageChangedAfterAssign_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
        R: Text;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        GlobalLanguage(1031);
        R := Format(V);
        GlobalLanguage(1033);
        Error('R=%1', R);
    end;

    [Test]
    procedure Format_NegativeLength_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=[%1]', Format(V, -12));
    end;

    [Test]
    procedure Format_Length12_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=[%1]', Format(V, 12));
    end;

    [Test]
    procedure Format_LiteralText_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=[%1]', Format(V, 0, 'x<Text>y'));
    end;

    [Test]
    procedure Format_TextWidth_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=[%1]', Format(V, 0, '<Text,3>'));
    end;

    [Test]
    procedure Format_StandardFormat4_SameError_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        asserterror Error('%1', Format(V, 0, 4));
        Error('R=%1', GetLastErrorText());
    end;

    [Test]
    procedure DotNet_ObjectArgument_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
        Conv: DotNet NotrConvert;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', Conv.ToString(V));
    end;

    [Test]
    procedure Variant_CaptionOverMaxLength_KeepsMain()
    var
        Row: Record "NOTR Long";
        V: Variant;
    begin
        Row.Long := Row.Long::B;
        V := Row.Long;
        Error('R=%1', Format(V, 0, 2));
    end;

    [Test]
    procedure Validate_MemberName_Language1030_KeepsMain()
    var
        RecRef: RecordRef;
        FR: FieldRef;
        R: Text;
    begin
        RecRef.Open(Database::"NOTR Row");
        FR := RecRef.Field(2);
        GlobalLanguage(1030);
        asserterror FR.Validate('Closed');
        R := GetLastErrorText();
        GlobalLanguage(1033);
        Error('R=%1', R);
    end;

    [Test]
    procedure Variant_ArrayElement_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: array[2] of Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V[1] := Row.Opt;
        Error('R=%1', Format(V[1]));
    end;

    [Test]
    procedure Variant_Global_KeepsMain()
    var
        Row: Record "NOTR Row";
    begin
        Row.Opt := Row.Opt::Closed;
        G := Row.Opt;
        Error('R=%1', Format(G));
    end;

    [Test]
    procedure Variant_VarParameter_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        PutInto(V, Row);
        Error('R=%1', Format(V));
    end;

    [Test]
    procedure Variant_ByValueParameterAssigned_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=%1', AssignedInto(V, Row));
    end;

    [Test]
    procedure Variant_SameObjectProcedure_KeepsMain()
    var
        Row: Record "NOTR Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=%1', FormatHere(Row.Opt));
    end;

    [Test]
    procedure Variant_EventPublisherParameter_KeepsMain()
    var
        Row: Record "NOTR Row";
        R: Text;
    begin
        Row.Opt := Row.Opt::Closed;
        Helper.OnVariant(Row.Opt, R);
        Error('R=%1', R);
    end;

    [Test]
    procedure Variant_TableExtensionField_KeepsMain()
    var
        Row: Record "NOTR Row";
        V: Variant;
    begin
        Row.ExtOpt := Row.ExtOpt::Closed;
        V := Row.ExtOpt;
        Error('R=%1', Format(V));
    end;

    [Test]
    procedure Variant_CodeunitVariable_Measured()
    var
        Row: Record "NOTR Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('R=%1', Helper.FormatOf(Row.Opt));
    end;

    [Test]
    procedure Variant_FieldModifiedByExtension_KeepsMain()
    var
        Row: Record "NOTR Row Modified";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('R=%1', Format(V));
    end;

    local procedure PutInto(var V: Variant; Row: Record "NOTR Row")
    begin
        V := Row.Opt;
    end;

    local procedure AssignedInto(V: Variant; Row: Record "NOTR Row"): Text
    begin
        V := Row.Opt;
        exit(Format(V));
    end;

    local procedure FormatHere(V: Variant): Text
    begin
        exit(Format(V));
    end;
}

dotnet
{
    assembly("mscorlib")
    {
        type("System.Convert"; NotrConvert) { }
    }
}
