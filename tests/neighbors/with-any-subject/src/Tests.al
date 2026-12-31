codeunit 63210 "NW Tests"
{
    Subtype = Test;

    local procedure Want(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, want %2', Got, Expected);
    end;

    local procedure MakeRow() Row: Record "NW Row"
    begin
        Row."No." := 'M';
    end;

    [Test]
    procedure RecordVariable()
    var
        Row: Record "NW Row";
    begin
        Row."No." := 'AB';
        with Row do
            Want("No.", 'AB');
    end;

    [Test]
    procedure RecordArrayElement()
    var
        Rows: array[2] of Record "NW Row";
    begin
        Rows[2]."No." := 'CD';
        with Rows[2] do
            Want("No.", 'CD');
    end;

    [Test]
    procedure RecordFunctionResultRead()
    begin
        with MakeRow() do
            Want("No.", 'M');
    end;

    [Test]
    procedure CodeunitInsideRecordVariable()
    var
        Row: Record "NW Row";
        C: Codeunit "NW Sub";
    begin
        C.SetNum(3);
        with Row do
            with C do
                Want(Format(GetNum()), '3');
    end;

    [Test]
    procedure CodeunitInsideArrayElement()
    var
        Rows: array[2] of Record "NW Row";
        C: Codeunit "NW Sub";
    begin
        C.SetNum(3);
        Rows[2]."No." := 'AB';
        with Rows[2] do
            with C do
                Want(Format(GetNum()) + "No.", '3AB');
    end;

    [Test]
    procedure CodeunitSubject()
    var
        C: Codeunit "NW Sub";
    begin
        with C do begin
            SetNum(5);
            Want(Format(GetNum()), '5');
        end;
    end;

    [Test]
    procedure CodeunitEmptyBlock()
    var
        C: Codeunit "NW Sub";
    begin
        with C do begin
        end;
    end;

    [Test]
    procedure CodeunitErrorInside()
    var
        C: Codeunit "NW Sub";
    begin
        with C do
            asserterror Boom();
        Want(GetLastErrorText(), 'boom');
    end;

    [Test]
    procedure ReportSubject()
    var
        R: Report "NW Report";
    begin
        with R do
            Want(Format(Seven()), '7');
    end;

    [Test]
    procedure XmlPortSubject()
    var
        X: XmlPort "NW Port";
    begin
        with X do
            Want(Format(Nine()), '9');
    end;

    [Test]
    procedure PageSubject()
    var
        P: Page "NW Page";
    begin
        with P do begin
            LookupMode(true);
            Want(Format(LookupMode), Format(true));
        end;
    end;

    [Test]
    procedure QuerySubject()
    var
        Row: Record "NW Row";
        Q: Query "NW Query";
        Got: Text;
    begin
        Row."No." := 'Q';
        Row.Insert();
        with Q do begin
            Open();
            if Read() then
                Got := NoCol;
            Close();
        end;
        Want(Got, 'Q');
    end;

    [Test]
    procedure InterfaceSubject()
    var
        C: Codeunit "NW Sub";
        I: Interface "NW IFace";
    begin
        I := C;
        with I do
            Want(Format(Four()), '4');
    end;

    [Test]
    procedure RecordRefSubject()
    var
        Ref: RecordRef;
    begin
        with Ref do begin
            Open(63200);
            Want(Format(Number), '63200');
            Close();
        end;
    end;

    [Test]
    procedure FieldRefSubject()
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(63200);
        F := Ref.Field(2);
        with F do
            Want(Name, 'Name');
    end;

    [Test]
    procedure FieldRefInsideCodeunit()
    var
        C: Codeunit "NW Sub";
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(63200);
        F := Ref.Field(2);
        with C do
            with F do
                Want(Name, 'Name');
    end;

    [Test]
    procedure CurrPageSubjectInsideWith()
    var
        P: Page "NW Protected";
    begin
        Want(Format(P.NestedCurrPage()), '5');
    end;

    [Test]
    procedure RecordFunctionResultWrite()
    begin
        with MakeRow() do
            Name := 'x';
    end;
}
