// The cells of corpus PR 2762 (tests/al-language/xml/XmlContentValues.al), and the shapes beside them.
codeunit 50112 "NB Xml Content Measured"
{
    Subtype = Test;

    // These run first: main answers them, and a refused test before them would flag main's result.
    [Test]
    procedure DeclarationSibling()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C); Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        C.ReplaceWith('s', Decl);
        Check(Nodes(E), 'T[x]T[s]T[<?xml version="1.0" encoding="utf-8" standalone="yes"?>]');
    end;

    [Test]
    procedure BeforeSelfStringBehindText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        C.AddBeforeSelf('s');
        Check(Nodes(E), 'T[x]T[s]E[c]');
    end;

    [Test]
    procedure AfterSelfStringOnText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        X.AddAfterSelf('s');
        Check(Nodes(E), 'T[x]T[s]');
    end;

    [Test]
    procedure AfterSelfIntegerOnText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        X.AddAfterSelf(5);
        Check(Nodes(E), 'T[x]T[5]');
    end;

    [Test]
    procedure DeclarationStringOnTextReceiver()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X); Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        X.AddAfterSelf(Decl, 's');
        Check(Nodes(E), 'T[x]T[<?xml version="1.0" encoding="utf-8" standalone="yes"?>]T[s]');
    end;

    [Test]
    procedure TextReceiverStringsAttributeAsBefore()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        asserterror X.AddAfterSelf('s', 't', XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x]T[s]T[t]');
    end;

    [Test]
    procedure VariantLabel()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); V := Lbl;
        E.Add(V);
        Check(Nodes(E), 'T[La <b>]');
    end;

    [Test]
    procedure AddFirstValueAttribute()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        asserterror E.AddFirst(D1, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), '');
    end;

    [Test]
    procedure AddFirstZeroDateAttribute()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.AddFirst(0D, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x]');
    end;

    [Test]
    procedure AddFirstNodeValueAttribute()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.AddFirst(XmlElement.Create('d'), D1, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'E[d]T[x]');
    end;

    [Test]
    procedure AddFirstValueAttributeUsed()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        if E.AddFirst(XmlElement.Create('d'), D1, XmlAttribute.Create('n', 'v')) then
            Error('expected false');
        Check(Nodes(E), 'E[d]T[x]');
    end;

    [Test]
    procedure BeforeSelfElementDEA()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        asserterror C.AddBeforeSelf(D1, XmlElement.Create('d'), XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x2026-03-05]E[d]E[c]');
    end;

    [Test]
    procedure AfterSelfElementEDA()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        asserterror C.AddAfterSelf(XmlElement.Create('d'), D1, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x]E[c]E[d]');
    end;

    [Test]
    procedure ReplaceElementDEA()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        asserterror C.ReplaceWith(D1, XmlElement.Create('d'), XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x2026-03-05]E[d]');
    end;

    [Test]
    procedure ReplaceElementDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        asserterror C.ReplaceWith(D1, XmlDocumentType.Create('r'));
        CheckArgument();
        Check(Nodes(E), 'T[x]');
    end;

    [Test]
    procedure BeforeSelfTextDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); Z := XmlText.Create('z'); E.Add(Z);
        asserterror Z.AddBeforeSelf(D1, XmlDocumentType.Create('r'));
        CheckArgument();
        Check(Nodes(E), 'T[x]T[z]');
    end;

    [Test]
    procedure AfterSelfTextDEA()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); Z := XmlText.Create('z'); E.Add(Z);
        asserterror Z.AddAfterSelf(D1, XmlElement.Create('d'), XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'T[x]T[z2026-03-05]E[d]');
    end;

    [Test]
    procedure ReplaceOnlyTextEDA()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        asserterror X.ReplaceWith(XmlElement.Create('d'), D1, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), 'E[d]');
    end;

    [Test]
    procedure ReplaceOnlyTextAttribute()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        asserterror X.ReplaceWith(D1, XmlAttribute.Create('n', 'v'));
        CheckArgument();
        Check(Nodes(E), '');
    end;

    [Test]
    procedure AddDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.Add(D1, XmlDocumentType.Create('r'));
        CheckArgument();
        Check(Nodes(E), 'T[x2026-03-05]');
    end;

    [Test]
    procedure AddFirstDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.AddFirst(D1, XmlDocumentType.Create('r'));
        CheckArgument();
        Check(Nodes(E), 'T[x]');
    end;

    [Test]
    procedure ReplaceNodesDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.ReplaceNodes(D1, XmlDocumentType.Create('r'));
        CheckArgument();
        Check(Nodes(E), 'T[2026-03-05]');
    end;

    [Test]
    procedure ReplaceOnlyCDataZeroDate()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); CD := XmlCData.Create('q'); E.Add(CD);
        CD.ReplaceWith(0D);
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceOnlyCDataEmptyText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); CD := XmlCData.Create('q'); E.Add(CD);
        CD.ReplaceWith('');
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceOnlyCommentZeroDate()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); Cm := XmlComment.Create('q'); E.Add(Cm);
        Cm.ReplaceWith(0D);
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceOnlyCommentEmptyText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); Cm := XmlComment.Create('q'); E.Add(Cm);
        Cm.ReplaceWith('');
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceOnlyPiZeroDate()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); Pi := XmlProcessingInstruction.Create('p', 'q'); E.Add(Pi);
        Pi.ReplaceWith(0D);
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceOnlyPiEmptyText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); Pi := XmlProcessingInstruction.Create('p', 'q'); E.Add(Pi);
        Pi.ReplaceWith('');
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure DeclarationCreate()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        E := XmlElement.Create('r', '', Decl, D1);
        Check(Nodes(E), 'T[<?xml version="1.0" encoding="utf-8" standalone="yes"?>2026-03-05]');
    end;

    [Test]
    procedure DeclarationAddFirstBesideText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        E.AddFirst(Decl, D1);
        Check(Nodes(E), 'T[<?xml version="1.0" encoding="utf-8" standalone="yes"?>2026-03-05]T[x]');
    end;

    [Test]
    procedure DeclarationReplaceNodes()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        E.ReplaceNodes(D1, Decl);
        Check(Nodes(E), 'T[2026-03-05<?xml version="1.0" encoding="utf-8" standalone="yes"?>]');
    end;

    [Test]
    procedure BeforeSelfIntegerOnOnlyText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X);
        X.AddBeforeSelf(1000);
        Check(Nodes(E), 'T[1000]T[x]');
    end;

    [Test]
    procedure DocAddDateUsed()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        Doc := XmlDocument.Create();
        if Doc.Add(D1) then
            Error('expected false');
    end;

    [Test]
    procedure SiblingValueAttributeUsed()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        if C.AddBeforeSelf(D1, XmlAttribute.Create('n', 'v')) then;
    end;

    [Test]
    procedure SiblingZeroDateDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); C := XmlElement.Create('c'); E.Add(C);
        asserterror C.ReplaceWith(0D, XmlDocumentType.Create('r'));
    end;

    [Test]
    procedure AddZeroDateDocType()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.Add(0D, XmlDocumentType.Create('r'));
    end;

    [Test]
    procedure ReplaceNodesDocTypeFirst()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); E.Add(XmlText.Create('x'));
        asserterror E.ReplaceNodes(XmlDocumentType.Create('r'), D1);
    end;

    [Test]
    procedure DeclarationValueOnTextReceiver()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        Pi: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Doc: XmlDocument;
        V: Variant;
        D1: Date;
        Lbl: Label 'La <b>';
    begin
        D1 := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r'); X := XmlText.Create('x'); E.Add(X); Decl := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        X.AddAfterSelf(Decl, D1);
    end;

    local procedure Nodes(E: XmlElement): Text
    var
        L: XmlNodeList;
        N: XmlNode;
        K: Text;
    begin
        L := E.GetChildNodes();
        foreach N in L do
            if N.IsXmlText() then
                K += 'T[' + N.AsXmlText().Value() + ']'
            else
                if N.IsXmlCData() then
                    K += 'CD[' + N.AsXmlCData().Value() + ']'
                else
                    K += 'E[' + N.AsXmlElement().Name() + ']';
        exit(K);
    end;

    local procedure Dump(E: XmlElement): Text
    var
        L: XmlNodeList;
        S: Text;
    begin
        E.WriteTo(S);
        L := E.GetChildNodes();
        exit(StrSubstNo('%1 n=%2 empty=%3', S, L.Count(), E.IsEmpty()));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        C: Char;
        CR: Char;
    begin
        C := 10;
        CR := 13;
        Actual := Actual.Replace(Format(CR), '').Replace(Format(C), '').Replace('  <', '<');
        if Actual <> Expected then
            Error('got %1, expected %2', Actual, Expected);
    end;

    local procedure CheckArgument()
    begin
        if GetLastErrorCode() <> 'Argument' then
            Error('got %1', GetLastErrorText());
    end;
}
