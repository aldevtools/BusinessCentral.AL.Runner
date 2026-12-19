codeunit 50798 "NXE Review2 Attr"
{
    // Round 2 (bot review of head dabe08e5de): an attribute given to AddFirst or AddAfterSelf next to empty strings, in every order and
    // count, and on elements with every kind of child node. The corpus branch probe-10977-xml-attr-create-cells (not pushed) measured
    // the same answer on 27.5, 28.5 and 29.0 for each: a statement raises an Argument error, the result used answers No, nothing changes.
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    local procedure ArgError(): Text
    begin
        exit('Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
    end;

    local procedure CallFirst(P: XmlElement; Form: Integer)
    var
        A: XmlAttribute;
    begin
        A := XmlAttribute.Create('k2', 'v2');
        case Form of
            1:
                P.AddFirst(A);
            2:
                P.AddFirst(A, '');
            3:
                P.AddFirst('', A);
            4:
                P.AddFirst('', A, '');
            5:
                P.AddFirst('', '', '', '', A);
        end;
    end;

    local procedure CallFirstRet(P: XmlElement; Form: Integer): Boolean
    var
        A: XmlAttribute;
    begin
        A := XmlAttribute.Create('k2', 'v2');
        case Form of
            1:
                exit(P.AddFirst(A));
            2:
                exit(P.AddFirst(A, ''));
            3:
                exit(P.AddFirst('', A));
            4:
                exit(P.AddFirst('', A, ''));
            5:
                exit(P.AddFirst('', '', '', '', A));
        end;
    end;

    local procedure CallAfter(P: XmlElement; Form: Integer)
    var
        A: XmlAttribute;
    begin
        A := XmlAttribute.Create('k2', 'v2');
        case Form of
            1:
                P.AddAfterSelf(A);
            2:
                P.AddAfterSelf(A, '');
            3:
                P.AddAfterSelf('', A);
            4:
                P.AddAfterSelf('', A, '');
            5:
                P.AddAfterSelf('', '', '', '', A);
        end;
    end;

    local procedure CallAfterRet(P: XmlElement; Form: Integer): Boolean
    var
        A: XmlAttribute;
    begin
        A := XmlAttribute.Create('k2', 'v2');
        case Form of
            1:
                exit(P.AddAfterSelf(A));
            2:
                exit(P.AddAfterSelf(A, ''));
            3:
                exit(P.AddAfterSelf('', A));
            4:
                exit(P.AddAfterSelf('', A, ''));
            5:
                exit(P.AddAfterSelf('', '', '', '', A));
        end;
    end;

    // Every form, statement and result used, on P as it is: raises or answers No, and P (with its parent R) is as it was.
    local procedure AllFormsFirst(P: XmlElement)
    var
        Form: Integer;
        Before: Text;
    begin
        Before := H.Shape(P);
        for Form := 1 to 5 do begin
            asserterror CallFirst(P, Form);
            H.Check(GetLastErrorText(), ArgError());
            H.Check(Format(CallFirstRet(P, Form)), 'No');
            H.Check(H.Shape(P), Before);
        end;
    end;

    local procedure AllFormsAfter(R: XmlElement; P: XmlElement)
    var
        Form: Integer;
        Before: Text;
    begin
        Before := H.Shape(R);
        for Form := 1 to 5 do begin
            asserterror CallAfter(P, Form);
            H.Check(GetLastErrorText(), ArgError());
            H.Check(Format(CallAfterRet(P, Form)), 'No');
            H.Check(H.Shape(R), Before);
        end;
    end;

    local procedure Wrap(P: XmlElement): XmlElement
    var
        R: XmlElement;
    begin
        R := XmlElement.Create('R');
        R.Add(P);
        exit(R);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_NoChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a');
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_EmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', '');
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_AttributeAndText()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), 'x');
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_AttributeAndEmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), '');
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_ElementChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlElement.Create('c'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_CommentChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlComment.Create('cm'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_CDataChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlCData.Create('cd'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_ProcessingInstructionChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlProcessingInstruction.Create('pi', 'data'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_AttributeAndCommentChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlComment.Create('cm'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_AttributeAndCDataChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlCData.Create('cd'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddFirst_AttributeNextToEmptyStrings_AttributeAndProcessingInstructionChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlProcessingInstruction.Create('pi', 'data'));
        AllFormsFirst(P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_NoChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a');
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_EmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', '');
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_AttributeAndText()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), 'x');
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_AttributeAndEmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), '');
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_ElementChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlElement.Create('c'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_CommentChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlComment.Create('cm'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_CDataChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlCData.Create('cd'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_ProcessingInstructionChildOnly()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlProcessingInstruction.Create('pi', 'data'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_AttributeAndCommentChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlComment.Create('cm'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_AttributeAndCDataChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlCData.Create('cd'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_AttributeAndProcessingInstructionChild()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), XmlProcessingInstruction.Create('pi', 'data'));
        AllFormsAfter(Wrap(P), P);
    end;

    [Test]
    procedure AddAfterSelf_AttributeNextToEmptyStrings_WithSiblings()
    var
        R: XmlElement;
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), 'x');
        R := XmlElement.Create('R');
        R.Add(XmlElement.Create('s1'));
        R.Add(P);
        R.Add(XmlElement.Create('s2'));
        AllFormsAfter(R, P);
    end;
}
