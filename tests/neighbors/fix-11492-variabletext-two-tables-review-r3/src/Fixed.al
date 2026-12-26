// The expected strings are what BC 28.5 gave on a standalone app for the same cells (corpus PR 2678, "LT XTF Write Tests").
codeunit 78969 "NB XTF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Variable_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'FOWN', 'AG', '1', false);
        R += S.RunCell('One V', 'FOWN', 'AG', '2', false);
        R += S.RunCell('One V', 'FOWN', 'AG', 'E', false);
        R += S.RunCell('One V', 'FOWN', 'F0', '1', false);
        R += S.RunCell('One V', 'FOWN', 'F0', '2', false);
        R += S.RunCell('One V', 'FOWN', 'F0', 'E', false);
        R += S.RunCell('One V', 'FOWN', 'F1', '1', false);
        R += S.RunCell('One V', 'FOWN', 'F1', '2', false);
        R += S.RunCell('One V', 'FOWN', 'F1', 'E', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;AG2=10,A!20,B~a10 a20 o20~10 20 30;;AGE=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F02=10,A!20,B~a10 a20 o20~10 20 30;;F0E=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;F12=10,A!20,B~a10 a20 o20~10 20 30;;F1E=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Variable_F30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'F30', 'AG', '1', false);
        R += S.RunCell('One V', 'F30', 'AG', '2', false);
        R += S.RunCell('One V', 'F30', 'AG', 'E', false);
        R += S.RunCell('One V', 'F30', 'F0', '1', false);
        R += S.RunCell('One V', 'F30', 'F0', '2', false);
        R += S.RunCell('One V', 'F30', 'F0', 'E', false);
        R += S.RunCell('One V', 'F30', 'F1', '1', false);
        R += S.RunCell('One V', 'F30', 'F1', '2', false);
        R += S.RunCell('One V', 'F30', 'F1', 'E', false);
        Check(R, 'AG1=10,A!30,C~a10 a30 o30~10 20 30;;AG2=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AGE=10,A!30,C~a10 a30 o30~10 20 30;;F01=10,A!30,C~a10 a30 o30~10 20 30;;F02=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F0E=10,A!30,C~a10 a30 o30~10 20 30;;F11=10,A!30,C~a10 a30 o30~10 20 30;;F12=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F1E=10,A!30,C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Variable_FNOT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'FNOT', 'AG', '1', false);
        R += S.RunCell('One V', 'FNOT', 'AG', '2', false);
        R += S.RunCell('One V', 'FNOT', 'AG', 'E', false);
        R += S.RunCell('One V', 'FNOT', 'F0', '1', false);
        R += S.RunCell('One V', 'FNOT', 'F0', '2', false);
        R += S.RunCell('One V', 'FNOT', 'F0', 'E', false);
        R += S.RunCell('One V', 'FNOT', 'F1', '1', false);
        R += S.RunCell('One V', 'FNOT', 'F1', '2', false);
        R += S.RunCell('One V', 'FNOT', 'F1', 'E', false);
        Check(R, 'AG1=10,A!30,C~a10 a30 o30~10 20 30;;AG2=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AGE=10,A!30,C~a10 a30 o30~10 20 30;;F01=10,A!30,C~a10 a30 o30~10 20 30;;F02=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F0E=10,A!30,C~a10 a30 o30~10 20 30;;F11=10,A!30,C~a10 a30 o30~10 20 30;;F12=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F1E=10,A!30,C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Variable_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'FALL', 'AG', '1', false);
        R += S.RunCell('One V', 'FALL', 'AG', '2', false);
        R += S.RunCell('One V', 'FALL', 'AG', 'E', false);
        R += S.RunCell('One V', 'FALL', 'F0', '1', false);
        R += S.RunCell('One V', 'FALL', 'F0', '2', false);
        R += S.RunCell('One V', 'FALL', 'F0', 'E', false);
        R += S.RunCell('One V', 'FALL', 'F1', '1', false);
        R += S.RunCell('One V', 'FALL', 'F1', '2', false);
        R += S.RunCell('One V', 'FALL', 'F1', 'E', false);
        Check(R, 'AG1=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AG2=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AGE=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F01=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F02=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F0E=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F11=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F12=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F1E=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Variable_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'MARK', 'AG', '1', false);
        R += S.RunCell('One V', 'MARK', 'AG', '2', false);
        R += S.RunCell('One V', 'MARK', 'AG', 'E', false);
        R += S.RunCell('One V', 'MARK', 'F0', '1', false);
        R += S.RunCell('One V', 'MARK', 'F0', '2', false);
        R += S.RunCell('One V', 'MARK', 'F0', 'E', false);
        R += S.RunCell('One V', 'MARK', 'F1', '1', false);
        R += S.RunCell('One V', 'MARK', 'F1', '2', false);
        R += S.RunCell('One V', 'MARK', 'F1', 'E', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;AG2=10,A!20,B~a10 a20 o20~10 20 30;;AGE=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F02=10,A!20,B~a10 a20 o20~10 20 30;;F0E=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;F12=10,A!20,B~a10 a20 o20~10 20 30;;F1E=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Variable_NEXT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'NEXT', 'AG', '1', false);
        R += S.RunCell('One V', 'NEXT', 'AG', '2', false);
        R += S.RunCell('One V', 'NEXT', 'AG', 'E', false);
        R += S.RunCell('One V', 'NEXT', 'F0', '1', false);
        R += S.RunCell('One V', 'NEXT', 'F0', '2', false);
        R += S.RunCell('One V', 'NEXT', 'F0', 'E', false);
        R += S.RunCell('One V', 'NEXT', 'F1', '1', false);
        R += S.RunCell('One V', 'NEXT', 'F1', '2', false);
        R += S.RunCell('One V', 'NEXT', 'F1', 'E', false);
        Check(R, 'AG1=20,B!30,C~a10 a30 o30~10 20 30;;AG2=10,A!30,C~a10 a20 o30~10 20 30;;AGE=20,B!30,C~a10 a30 o30~10 20 30;;F01=20,B!30,C~a10 a30 o30~10 20 30;;F02=10,A!30,C~a10 a20 o30~10 20 30;;F0E=20,B!30,C~a10 a30 o30~10 20 30;;F11=10,B!30,C~a10 a30 o30~10 20 30;;F12=10,A!20,C~a10 a20 o30~10 20 30;;F1E=10,B!30,C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Variable_COMPANY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'COMPANY', 'AG', '1', false);
        R += S.RunCell('One V', 'COMPANY', 'AG', '2', false);
        R += S.RunCell('One V', 'COMPANY', 'AG', 'E', false);
        R += S.RunCell('One V', 'COMPANY', 'F0', '1', false);
        R += S.RunCell('One V', 'COMPANY', 'F0', '2', false);
        R += S.RunCell('One V', 'COMPANY', 'F0', 'E', false);
        R += S.RunCell('One V', 'COMPANY', 'F1', '1', false);
        R += S.RunCell('One V', 'COMPANY', 'F1', '2', false);
        R += S.RunCell('One V', 'COMPANY', 'F1', 'E', false);
        Check(R, 'AG1=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AG2=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;AGE=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F01=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F02=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F0E=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F11=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F12=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;F1E=10,A!20,B!30,C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Variable_DELOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DELOWN', 'AG', '1', false);
        R += S.RunCell('One V', 'DELOWN', 'AG', '2', false);
        R += S.RunCell('One V', 'DELOWN', 'AG', 'E', false);
        R += S.RunCell('One V', 'DELOWN', 'F0', '1', false);
        R += S.RunCell('One V', 'DELOWN', 'F0', '2', false);
        R += S.RunCell('One V', 'DELOWN', 'F0', 'E', false);
        R += S.RunCell('One V', 'DELOWN', 'F1', '1', false);
        R += S.RunCell('One V', 'DELOWN', 'F1', '2', false);
        R += S.RunCell('One V', 'DELOWN', 'F1', 'E', false);
        Check(R, 'AG1=10,A!20,B!30,C~a10 a20 a30 o30~20 30;;AG2=10,A!20,B!30,C~a10 a20 a30 o30~10 30;;AGE=10,A!20,B!30,C~a10 a20 a30 o30~;;F01=10,A!20,B!30,C~a10 a20 a30 o30~20 30;;F02=10,A!20,B!30,C~a10 a20 a30 o30~10 30;;F0E=10,A!20,B!30,C~a10 a20 a30 o30~;;F11=10,A!20,B!30,C~a10 a20 a30 o30~20 30;;F12=10,A!20,B!30,C~a10 a20 a30 o30~10 30;;F1E=10,A!20,B!30,C~a10 a20 a30 o30~;;');
    end;

    [Test]
    procedure Variable_DEL20()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20', 'AG', '1', false);
        R += S.RunCell('One V', 'DEL20', 'F0', '1', false);
        R += S.RunCell('One V', 'DEL20', 'F1', '1', false);
        Check(R, 'AG1=10,A!30,C~a10 a30 o30~10 30;;F01=10,A!30,C~a10 a30 o30~10 30;;F11=10,A!30,C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+FOWN', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+FOWN', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+FOWN', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C~a10 a30 o30~10 30;;F0S=10,A!30,C~a10 a30 o30~10 30;;F1S=10,A!30,C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+FALL', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+FALL', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+FALL', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C~a10 a30 o30~10 30;;F0S=10,A!30,C~a10 a30 o30~10 30;;F1S=10,A!30,C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+HIGH', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+HIGH', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+HIGH', 'F1', 'S', false);
        Check(R, 'AGS=10,A!1030,C~a10 a30 o1030~10 30;;F0S=10,A!1030,C~a10 a30 o1030~10 30;;F1S=10,A!30,C~a10 a30 o1030~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+TO10', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+TO10', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+TO10', 'F1', 'S', false);
        Check(R, 'AGS=10,A!10,C!30,C~a10 a30 a30 o30~10 30;;F0S=10,A!10,C!30,C~a10 a30 a30 o30~10 30;;F1S=10,A!30,C!30,C~a10 a30 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+TO30', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+TO30', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+TO30', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C~a10 a30 o30~10 30;;F0S=10,A!30,C~a10 a30 o30~10 30;;F1S=10,A!30,C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+DESC', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+DESC', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+DESC', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;F0S=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;F1S=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+KEY', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+KEY', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+KEY', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;F0S=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;F1S=10,A!30,C!10,A~a10 a30 a10 o10~10 30;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+RENHIGH', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+RENHIGH', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+RENHIGH', 'F1', 'S', false);
        Check(R, 'AGS=10,A!1030,C~a10 a30 o1030~10 1030;;F0S=10,A!1030,C~a10 a30 o1030~10 1030;;F1S=10,A!30,C~a10 a30 o1030~10 1030;;');
    end;

    [Test]
    procedure Variable_DEL20_Then_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'DEL20+MARK', 'AG', 'S', false);
        R += S.RunCell('One V', 'DEL20+MARK', 'F0', 'S', false);
        R += S.RunCell('One V', 'DEL20+MARK', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,C~a10 a30 o30~10 30;;F0S=10,A!30,C~a10 a30 o30~10 30;;F1S=10,A!30,C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Variable_INS15()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15', 'AG', '1', false);
        R += S.RunCell('One V', 'INS15', 'F0', '1', false);
        R += S.RunCell('One V', 'INS15', 'F1', '1', false);
        Check(R, 'AG1=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;F01=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;F11=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+FOWN', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+FOWN', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+FOWN', 'F1', 'S', false);
        Check(R, 'AGS=10,A!15,M~a10 a15 o15~10 15 20 30;;F0S=10,A!15,M~a10 a15 o15~10 15 20 30;;F1S=10,A!15,M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+FALL', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+FALL', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+FALL', 'F1', 'S', false);
        Check(R, 'AGS=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;F0S=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;F1S=10,A!15,M!20,B!30,C~a10 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+HIGH', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+HIGH', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+HIGH', 'F1', 'S', false);
        Check(R, 'AGS=10,A!1015,M~a10 a15 o1015~10 15 20 30;;F0S=10,A!1015,M~a10 a15 o1015~10 15 20 30;;F1S=10,A!15,M~a10 a15 o1015~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+TO10', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+TO10', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+TO10', 'F1', 'S', false);
        Check(R, 'AGS=10,A!10,M!15,M!20,B!30,C~a10 a15 a15 a20 a30 o30~10 15 20 30;;F0S=10,A!10,M!15,M!20,B!30,C~a10 a15 a15 a20 a30 o30~10 15 20 30;;F1S=10,A!15,M!15,M!20,B!30,C~a10 a15 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+TO30', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+TO30', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+TO30', 'F1', 'S', false);
        Check(R, 'AGS=10,A!30,M~a10 a15 o30~10 15 20 30;;F0S=10,A!30,M~a10 a15 o30~10 15 20 30;;F1S=10,A!15,M~a10 a15 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+DESC', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+DESC', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+DESC', 'F1', 'S', false);
        Check(R, 'AGS=10,A!15,M!10,A~a10 a15 a10 o10~10 15 20 30;;F0S=10,A!15,M!10,A~a10 a15 a10 o10~10 15 20 30;;F1S=10,A!15,M!10,A~a10 a15 a10 o10~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+KEY', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+KEY', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+KEY', 'F1', 'S', false);
        Check(R, 'AGS=10,A!15,M~a10 a15 o15~10 15 20 30;;F0S=10,A!15,M~a10 a15 o15~10 15 20 30;;F1S=10,A!15,M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure Variable_INS15_Then_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+RENHIGH', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+RENHIGH', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+RENHIGH', 'F1', 'S', false);
        Check(R, 'AGS=10,A!1015,M~a10 a15 o1015~10 20 30 1015;;F0S=10,A!1015,M~a10 a15 o1015~10 20 30 1015;;F1S=10,A!15,M~a10 a15 o1015~10 20 30 1015;;');
    end;

    [Test]
    procedure Variable_INS15_Then_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One V', 'INS15+MARK', 'AG', 'S', false);
        R += S.RunCell('One V', 'INS15+MARK', 'F0', 'S', false);
        R += S.RunCell('One V', 'INS15+MARK', 'F1', 'S', false);
        Check(R, 'AGS=10,A!15,M~a10 a15 o15~10 15 20 30;;F0S=10,A!15,M~a10 a15 o15~10 15 20 30;;F1S=10,A!15,M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure VariableOnce_NONE()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'NONE', 'AG', '1', false);
        R += S.RunCell('Once V', 'NONE', 'F0', '1', false);
        R += S.RunCell('Once V', 'NONE', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~10 20 30;;F01=10,A~a10 o20~10 20 30;;F11=10,A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'HIGH', 'AG', '1', false);
        R += S.RunCell('Once V', 'HIGH', 'F0', '1', false);
        R += S.RunCell('Once V', 'HIGH', 'F1', '1', false);
        Check(R, 'AG1=1010,A~a10 o1010~10 20 30;;F01=1010,A~a10 o1010~10 20 30;;F11=10,A~a10 o1010~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_ZERO()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'ZERO', 'AG', '1', false);
        R += S.RunCell('Once V', 'ZERO', 'F0', '1', false);
        R += S.RunCell('Once V', 'ZERO', 'F1', '1', false);
        Check(R, 'AG1=0,A~a10 o10~10 20 30;;F01=0,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'TO10', 'AG', '1', false);
        R += S.RunCell('Once V', 'TO10', 'F0', '1', false);
        R += S.RunCell('Once V', 'TO10', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~10 20 30;;F01=10,A~a10 o20~10 20 30;;F11=10,A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'TO30', 'AG', '1', false);
        R += S.RunCell('Once V', 'TO30', 'F0', '1', false);
        R += S.RunCell('Once V', 'TO30', 'F1', '1', false);
        Check(R, 'AG1=30,A~a10 o30~10 20 30;;F01=30,A~a10 o30~10 20 30;;F11=10,A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'RENHIGH', 'AG', '1', false);
        R += S.RunCell('Once V', 'RENHIGH', 'F0', '1', false);
        R += S.RunCell('Once V', 'RENHIGH', 'F1', '1', false);
        Check(R, 'AG1=1010,A~a10 o1010~20 30 1010;;F01=1010,A~a10 o1010~20 30 1010;;F11=10,A~a10 o1010~20 30 1010;;');
    end;

    [Test]
    procedure VariableOnce_RENMID()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'RENMID', 'AG', '1', false);
        R += S.RunCell('Once V', 'RENMID', 'F0', '1', false);
        R += S.RunCell('Once V', 'RENMID', 'F1', '1', false);
        Check(R, 'AG1=25,A~a10 o30~20 25 30;;F01=25,A~a10 o30~20 25 30;;F11=10,A~a10 o30~20 25 30;;');
    end;

    [Test]
    procedure VariableOnce_RESET()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'RESET', 'AG', '1', false);
        R += S.RunCell('Once V', 'RESET', 'F0', '1', false);
        R += S.RunCell('Once V', 'RESET', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~10 20 30;;F01=10,A~a10 o20~10 20 30;;F11=10,A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'KEY', 'AG', '1', false);
        R += S.RunCell('Once V', 'KEY', 'F0', '1', false);
        R += S.RunCell('Once V', 'KEY', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'DESC', 'AG', '1', false);
        R += S.RunCell('Once V', 'DESC', 'F0', '1', false);
        R += S.RunCell('Once V', 'DESC', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_KEYDESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'KEYDESC', 'AG', '1', false);
        R += S.RunCell('Once V', 'KEYDESC', 'F0', '1', false);
        R += S.RunCell('Once V', 'KEYDESC', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o30~10 20 30;;F01=10,A~a10 o30~10 20 30;;F11=10,A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'FOWN', 'AG', '1', false);
        R += S.RunCell('Once V', 'FOWN', 'F0', '1', false);
        R += S.RunCell('Once V', 'FOWN', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_F30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'F30', 'AG', '1', false);
        R += S.RunCell('Once V', 'F30', 'F0', '1', false);
        R += S.RunCell('Once V', 'F30', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o30~10 20 30;;F01=10,A~a10 o30~10 20 30;;F11=10,A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_FNOT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'FNOT', 'AG', '1', false);
        R += S.RunCell('Once V', 'FNOT', 'F0', '1', false);
        R += S.RunCell('Once V', 'FNOT', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o30~10 20 30;;F01=10,A~a10 o30~10 20 30;;F11=10,A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'FALL', 'AG', '1', false);
        R += S.RunCell('Once V', 'FALL', 'F0', '1', false);
        R += S.RunCell('Once V', 'FALL', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~10 20 30;;F01=10,A~a10 o20~10 20 30;;F11=10,A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'MARK', 'AG', '1', false);
        R += S.RunCell('Once V', 'MARK', 'F0', '1', false);
        R += S.RunCell('Once V', 'MARK', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o10~10 20 30;;F01=10,A~a10 o10~10 20 30;;F11=10,A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_NEXT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'NEXT', 'AG', '1', false);
        R += S.RunCell('Once V', 'NEXT', 'F0', '1', false);
        R += S.RunCell('Once V', 'NEXT', 'F1', '1', false);
        Check(R, 'AG1=20,B~a10 o30~10 20 30;;F01=20,B~a10 o30~10 20 30;;F11=10,B~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_COMPANY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'COMPANY', 'AG', '1', false);
        R += S.RunCell('Once V', 'COMPANY', 'F0', '1', false);
        R += S.RunCell('Once V', 'COMPANY', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~10 20 30;;F01=10,A~a10 o20~10 20 30;;F11=10,A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure VariableOnce_DELOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'DELOWN', 'AG', '1', false);
        R += S.RunCell('Once V', 'DELOWN', 'F0', '1', false);
        R += S.RunCell('Once V', 'DELOWN', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o20~20 30;;F01=10,A~a10 o20~20 30;;F11=10,A~a10 o20~20 30;;');
    end;

    [Test]
    procedure VariableOnce_DEL20()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'DEL20', 'AG', '1', false);
        R += S.RunCell('Once V', 'DEL20', 'F0', '1', false);
        R += S.RunCell('Once V', 'DEL20', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o30~10 30;;F01=10,A~a10 o30~10 30;;F11=10,A~a10 o30~10 30;;');
    end;

    [Test]
    procedure VariableOnce_INS15()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once V', 'INS15', 'AG', '1', false);
        R += S.RunCell('Once V', 'INS15', 'F0', '1', false);
        R += S.RunCell('Once V', 'INS15', 'F1', '1', false);
        Check(R, 'AG1=10,A~a10 o15~10 15 20 30;;F01=10,A~a10 o15~10 15 20 30;;F11=10,A~a10 o15~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_NONE()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'NONE', 'AG', 'E', false);
        R += S.RunCell('One F', 'NONE', 'AG', 'E', true);
        Check(R, 'AGE=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!20  B~a10 a20 o20~10 20 30;;');
    end;

    [Test]
    procedure Fixed_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'HIGH', 'AG', '1', false);
        R += S.RunCell('One F', 'HIGH', 'AG', '2', false);
        R += S.RunCell('One F', 'HIGH', 'AG', 'E', false);
        R += S.RunCell('One F', 'HIGH', 'F0', '1', false);
        R += S.RunCell('One F', 'HIGH', 'F0', '2', false);
        R += S.RunCell('One F', 'HIGH', 'F0', 'E', false);
        R += S.RunCell('One F', 'HIGH', 'F1', '1', false);
        R += S.RunCell('One F', 'HIGH', 'F1', '2', false);
        R += S.RunCell('One F', 'HIGH', 'F1', 'E', false);
        Check(R, 'AG1=1010A~a10 o1010~10 20 30;;AG2=10  A!1020B~a10 a20 o1020~10 20 30;;AGE=1010A~a10 o1010~10 20 30;;F01=1010A~a10 o1010~10 20 30;;F02=10  A!1020B~a10 a20 o1020~10 20 30;;F0E=1010A~a10 o1010~10 20 30;;F11=10  A~a10 o1010~10 20 30;;F12=10  A!20  B~a10 a20 o1020~10 20 30;;F1E=10  A~a10 o1010~10 20 30;;');
    end;

    [Test]
    procedure Fixed_ZERO()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'ZERO', 'AG', '1', false);
        R += S.RunCell('One F', 'ZERO', 'AG', '2', false);
        R += S.RunCell('One F', 'ZERO', 'AG', 'E', false);
        R += S.RunCell('One F', 'ZERO', 'F0', '1', false);
        R += S.RunCell('One F', 'ZERO', 'F0', '2', false);
        R += S.RunCell('One F', 'ZERO', 'F0', 'E', false);
        R += S.RunCell('One F', 'ZERO', 'F1', '1', false);
        R += S.RunCell('One F', 'ZERO', 'F1', '2', false);
        R += S.RunCell('One F', 'ZERO', 'F1', 'E', false);
        Check(R, 'AG1=0   A!10  A!20  B!30  C~a10 a10 a20 a30 o30~10 20 30;;AG2=10  A!0   B!10  A!20  B!30  C~a10 a20 a10 a20 a30 o30~10 20 30;;AGE=0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A~a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 o10~10 20 30;;F01=0   A!10  A!20  B!30  C~a10 a10 a20 a30 o30~10 20 30;;F02=10  A!0   B!10  A!20  B!30  C~a10 a20 a10 a20 a30 o30~10 20 30;;F0E=0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A!0   A~a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 o10~10 20 30;;F11=10  A!10  A!20  B!30  C~a10 a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!10  A!20  B!30  C~a10 a20 a10 a20 a30 o30~10 20 30;;F1E=10  A!10  A!10  A!10  A!10  A!10  A!10  A!10  A!10  A!10  A!10  A!10  A~a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Fixed_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'TO10', 'AG', '1', false);
        R += S.RunCell('One F', 'TO10', 'AG', '2', false);
        R += S.RunCell('One F', 'TO10', 'AG', 'E', false);
        R += S.RunCell('One F', 'TO10', 'F0', '1', false);
        R += S.RunCell('One F', 'TO10', 'F0', '2', false);
        R += S.RunCell('One F', 'TO10', 'F0', 'E', false);
        R += S.RunCell('One F', 'TO10', 'F1', '1', false);
        R += S.RunCell('One F', 'TO10', 'F1', '2', false);
        R += S.RunCell('One F', 'TO10', 'F1', 'E', false);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AG2=10  A!10  B!20  B!30  C~a10 a20 a20 a30 o30~10 20 30;;AGE=10  A!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B~a10 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 o20~10 20 30;;F01=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F02=10  A!10  B!20  B!30  C~a10 a20 a20 a30 o30~10 20 30;;F0E=10  A!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B!10  B~a10 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 o20~10 20 30;;F11=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!20  B!30  C~a10 a20 a20 a30 o30~10 20 30;;F1E=10  A!20  B!20  B!20  B!20  B!20  B!20  B!20  B!20  B!20  B!20  B!20  B~a10 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 a20 o20~10 20 30;;');
    end;

    [Test]
    procedure Fixed_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'TO30', 'AG', '1', false);
        R += S.RunCell('One F', 'TO30', 'AG', '2', false);
        R += S.RunCell('One F', 'TO30', 'AG', 'E', false);
        R += S.RunCell('One F', 'TO30', 'F0', '1', false);
        R += S.RunCell('One F', 'TO30', 'F0', '2', false);
        R += S.RunCell('One F', 'TO30', 'F0', 'E', false);
        R += S.RunCell('One F', 'TO30', 'F1', '1', false);
        R += S.RunCell('One F', 'TO30', 'F1', '2', false);
        R += S.RunCell('One F', 'TO30', 'F1', 'E', false);
        Check(R, 'AG1=30  A~a10 o30~10 20 30;;AG2=10  A!30  B~a10 a20 o30~10 20 30;;AGE=30  A~a10 o30~10 20 30;;F01=30  A~a10 o30~10 20 30;;F02=10  A!30  B~a10 a20 o30~10 20 30;;F0E=30  A~a10 o30~10 20 30;;F11=10  A~a10 o30~10 20 30;;F12=10  A!20  B~a10 a20 o30~10 20 30;;F1E=10  A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'RENHIGH', 'AG', '1', false);
        R += S.RunCell('One F', 'RENHIGH', 'AG', '2', false);
        R += S.RunCell('One F', 'RENHIGH', 'AG', 'E', false);
        R += S.RunCell('One F', 'RENHIGH', 'F0', '1', false);
        R += S.RunCell('One F', 'RENHIGH', 'F0', '2', false);
        R += S.RunCell('One F', 'RENHIGH', 'F0', 'E', false);
        R += S.RunCell('One F', 'RENHIGH', 'F1', '1', false);
        R += S.RunCell('One F', 'RENHIGH', 'F1', '2', false);
        R += S.RunCell('One F', 'RENHIGH', 'F1', 'E', false);
        Check(R, 'AG1=1010A~a10 o1010~20 30 1010;;AG2=10  A!1020B~a10 a20 o1020~10 30 1020;;AGE=1010A~a10 o1010~20 30 1010;;F01=1010A~a10 o1010~20 30 1010;;F02=10  A!1020B~a10 a20 o1020~10 30 1020;;F0E=1010A~a10 o1010~20 30 1010;;F11=10  A~a10 o1010~20 30 1010;;F12=10  A!20  B~a10 a20 o1020~10 30 1020;;F1E=10  A~a10 o1010~20 30 1010;;');
    end;

    [Test]
    procedure Fixed_RENMID()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'RENMID', 'AG', '1', false);
        R += S.RunCell('One F', 'RENMID', 'AG', '2', false);
        R += S.RunCell('One F', 'RENMID', 'AG', 'E', false);
        R += S.RunCell('One F', 'RENMID', 'F0', '1', false);
        R += S.RunCell('One F', 'RENMID', 'F0', '2', false);
        R += S.RunCell('One F', 'RENMID', 'F0', 'E', false);
        R += S.RunCell('One F', 'RENMID', 'F1', '1', false);
        R += S.RunCell('One F', 'RENMID', 'F1', '2', false);
        R += S.RunCell('One F', 'RENMID', 'F1', 'E', false);
        Check(R, 'AG1=25  A!30  C~a10 a30 o30~20 25 30;;AG2=10  A!25  B!30  C~a10 a20 a30 o30~10 25 30;;AGE=ERR The record in table XTF Row already exists. Identification fields and values: Id=''25''~a10 a30 ~10 20 30;;F01=25  A!30  C~a10 a30 o30~20 25 30;;F02=10  A!25  B!30  C~a10 a20 a30 o30~10 25 30;;F0E=ERR The record in table XTF Row already exists. Identification fields and values: Id=''25''~a10 a30 ~10 20 30;;F11=10  A!30  C~a10 a30 o30~20 25 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 25 30;;F1E=ERR The record in table XTF Row already exists. Identification fields and values: Id=''25''~a10 a30 ~10 20 30;;');
    end;

    [Test]
    procedure Fixed_RESET()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'RESET', 'AG', '1', false);
        R += S.RunCell('One F', 'RESET', 'AG', '2', false);
        R += S.RunCell('One F', 'RESET', 'AG', 'E', false);
        R += S.RunCell('One F', 'RESET', 'F0', '1', false);
        R += S.RunCell('One F', 'RESET', 'F0', '2', false);
        R += S.RunCell('One F', 'RESET', 'F0', 'E', false);
        R += S.RunCell('One F', 'RESET', 'F1', '1', false);
        R += S.RunCell('One F', 'RESET', 'F1', '2', false);
        R += S.RunCell('One F', 'RESET', 'F1', 'E', false);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F01=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F11=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'KEY', 'AG', '1', false);
        R += S.RunCell('One F', 'KEY', 'AG', '2', false);
        R += S.RunCell('One F', 'KEY', 'AG', 'E', false);
        R += S.RunCell('One F', 'KEY', 'F0', '1', false);
        R += S.RunCell('One F', 'KEY', 'F0', '2', false);
        R += S.RunCell('One F', 'KEY', 'F0', 'E', false);
        R += S.RunCell('One F', 'KEY', 'F1', '1', false);
        R += S.RunCell('One F', 'KEY', 'F1', '2', false);
        R += S.RunCell('One F', 'KEY', 'F1', 'E', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;AG2=10  A!20  B!30  C!10  A~a10 a20 a30 a10 o10~10 20 30;;AGE=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F02=10  A!20  B!30  C!10  A~a10 a20 a30 a10 o10~10 20 30;;F0E=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;F12=10  A!20  B!30  C!10  A~a10 a20 a30 a10 o10~10 20 30;;F1E=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Fixed_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DESC', 'AG', '1', false);
        R += S.RunCell('One F', 'DESC', 'AG', '2', false);
        R += S.RunCell('One F', 'DESC', 'AG', 'E', false);
        R += S.RunCell('One F', 'DESC', 'F0', '1', false);
        R += S.RunCell('One F', 'DESC', 'F0', '2', false);
        R += S.RunCell('One F', 'DESC', 'F0', 'E', false);
        R += S.RunCell('One F', 'DESC', 'F1', '1', false);
        R += S.RunCell('One F', 'DESC', 'F1', '2', false);
        R += S.RunCell('One F', 'DESC', 'F1', 'E', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;AG2=10  A!20  B!10  A~a10 a20 a10 o10~10 20 30;;AGE=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F02=10  A!20  B!10  A~a10 a20 a10 o10~10 20 30;;F0E=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;F12=10  A!20  B!10  A~a10 a20 a10 o10~10 20 30;;F1E=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Fixed_KEYDESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'KEYDESC', 'AG', '1', false);
        R += S.RunCell('One F', 'KEYDESC', 'AG', '2', false);
        R += S.RunCell('One F', 'KEYDESC', 'AG', 'E', false);
        R += S.RunCell('One F', 'KEYDESC', 'F0', '1', false);
        R += S.RunCell('One F', 'KEYDESC', 'F0', '2', false);
        R += S.RunCell('One F', 'KEYDESC', 'F0', 'E', false);
        R += S.RunCell('One F', 'KEYDESC', 'F1', '1', false);
        R += S.RunCell('One F', 'KEYDESC', 'F1', '2', false);
        R += S.RunCell('One F', 'KEYDESC', 'F1', 'E', false);
        Check(R, 'AG1=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;AG2=10  A!20  B~a10 a20 o20~10 20 30;;AGE=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;F01=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;F02=10  A!20  B~a10 a20 o20~10 20 30;;F0E=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;F11=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;F12=10  A!20  B~a10 a20 o20~10 20 30;;F1E=10  A!30  C!20  B~a10 a30 a20 o20~10 20 30;;');
    end;

    [Test]
    procedure Fixed_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'FOWN', 'AG', '1', false);
        R += S.RunCell('One F', 'FOWN', 'AG', '2', false);
        R += S.RunCell('One F', 'FOWN', 'AG', 'E', false);
        R += S.RunCell('One F', 'FOWN', 'F0', '1', false);
        R += S.RunCell('One F', 'FOWN', 'F0', '2', false);
        R += S.RunCell('One F', 'FOWN', 'F0', 'E', false);
        R += S.RunCell('One F', 'FOWN', 'F1', '1', false);
        R += S.RunCell('One F', 'FOWN', 'F1', '2', false);
        R += S.RunCell('One F', 'FOWN', 'F1', 'E', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;AG2=10  A!20  B~a10 a20 o20~10 20 30;;AGE=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F02=10  A!20  B~a10 a20 o20~10 20 30;;F0E=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;F12=10  A!20  B~a10 a20 o20~10 20 30;;F1E=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Fixed_F30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'F30', 'AG', '1', false);
        R += S.RunCell('One F', 'F30', 'AG', '2', false);
        R += S.RunCell('One F', 'F30', 'AG', 'E', false);
        R += S.RunCell('One F', 'F30', 'F0', '1', false);
        R += S.RunCell('One F', 'F30', 'F0', '2', false);
        R += S.RunCell('One F', 'F30', 'F0', 'E', false);
        R += S.RunCell('One F', 'F30', 'F1', '1', false);
        R += S.RunCell('One F', 'F30', 'F1', '2', false);
        R += S.RunCell('One F', 'F30', 'F1', 'E', false);
        Check(R, 'AG1=10  A!30  C~a10 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!30  C~a10 a30 o30~10 20 30;;F01=10  A!30  C~a10 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!30  C~a10 a30 o30~10 20 30;;F11=10  A!30  C~a10 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!30  C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_FNOT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'FNOT', 'AG', '1', false);
        R += S.RunCell('One F', 'FNOT', 'AG', '2', false);
        R += S.RunCell('One F', 'FNOT', 'AG', 'E', false);
        R += S.RunCell('One F', 'FNOT', 'F0', '1', false);
        R += S.RunCell('One F', 'FNOT', 'F0', '2', false);
        R += S.RunCell('One F', 'FNOT', 'F0', 'E', false);
        R += S.RunCell('One F', 'FNOT', 'F1', '1', false);
        R += S.RunCell('One F', 'FNOT', 'F1', '2', false);
        R += S.RunCell('One F', 'FNOT', 'F1', 'E', false);
        Check(R, 'AG1=10  A!30  C~a10 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!30  C~a10 a30 o30~10 20 30;;F01=10  A!30  C~a10 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!30  C~a10 a30 o30~10 20 30;;F11=10  A!30  C~a10 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!30  C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'FALL', 'AG', '1', false);
        R += S.RunCell('One F', 'FALL', 'AG', '2', false);
        R += S.RunCell('One F', 'FALL', 'AG', 'E', false);
        R += S.RunCell('One F', 'FALL', 'F0', '1', false);
        R += S.RunCell('One F', 'FALL', 'F0', '2', false);
        R += S.RunCell('One F', 'FALL', 'F0', 'E', false);
        R += S.RunCell('One F', 'FALL', 'F1', '1', false);
        R += S.RunCell('One F', 'FALL', 'F1', '2', false);
        R += S.RunCell('One F', 'FALL', 'F1', 'E', false);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F01=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F11=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'MARK', 'AG', '1', false);
        R += S.RunCell('One F', 'MARK', 'AG', '2', false);
        R += S.RunCell('One F', 'MARK', 'AG', 'E', false);
        R += S.RunCell('One F', 'MARK', 'F0', '1', false);
        R += S.RunCell('One F', 'MARK', 'F0', '2', false);
        R += S.RunCell('One F', 'MARK', 'F0', 'E', false);
        R += S.RunCell('One F', 'MARK', 'F1', '1', false);
        R += S.RunCell('One F', 'MARK', 'F1', '2', false);
        R += S.RunCell('One F', 'MARK', 'F1', 'E', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;AG2=10  A!20  B~a10 a20 o20~10 20 30;;AGE=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F02=10  A!20  B~a10 a20 o20~10 20 30;;F0E=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;F12=10  A!20  B~a10 a20 o20~10 20 30;;F1E=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Fixed_NEXT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'NEXT', 'AG', '1', false);
        R += S.RunCell('One F', 'NEXT', 'AG', '2', false);
        R += S.RunCell('One F', 'NEXT', 'AG', 'E', false);
        R += S.RunCell('One F', 'NEXT', 'F0', '1', false);
        R += S.RunCell('One F', 'NEXT', 'F0', '2', false);
        R += S.RunCell('One F', 'NEXT', 'F0', 'E', false);
        R += S.RunCell('One F', 'NEXT', 'F1', '1', false);
        R += S.RunCell('One F', 'NEXT', 'F1', '2', false);
        R += S.RunCell('One F', 'NEXT', 'F1', 'E', false);
        Check(R, 'AG1=20  B!30  C~a10 a30 o30~10 20 30;;AG2=10  A!30  C~a10 a20 o30~10 20 30;;AGE=20  B!30  C~a10 a30 o30~10 20 30;;F01=20  B!30  C~a10 a30 o30~10 20 30;;F02=10  A!30  C~a10 a20 o30~10 20 30;;F0E=20  B!30  C~a10 a30 o30~10 20 30;;F11=10  B!30  C~a10 a30 o30~10 20 30;;F12=10  A!20  C~a10 a20 o30~10 20 30;;F1E=10  B!30  C~a10 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_COMPANY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'COMPANY', 'AG', '1', false);
        R += S.RunCell('One F', 'COMPANY', 'AG', '2', false);
        R += S.RunCell('One F', 'COMPANY', 'AG', 'E', false);
        R += S.RunCell('One F', 'COMPANY', 'F0', '1', false);
        R += S.RunCell('One F', 'COMPANY', 'F0', '2', false);
        R += S.RunCell('One F', 'COMPANY', 'F0', 'E', false);
        R += S.RunCell('One F', 'COMPANY', 'F1', '1', false);
        R += S.RunCell('One F', 'COMPANY', 'F1', '2', false);
        R += S.RunCell('One F', 'COMPANY', 'F1', 'E', false);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F01=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F11=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_RESET_View()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'RESET', 'AG', '1', true);
        R += S.RunCell('One F', 'RESET', 'AG', '2', true);
        R += S.RunCell('One F', 'RESET', 'AG', 'E', true);
        R += S.RunCell('One F', 'RESET', 'F0', '1', true);
        R += S.RunCell('One F', 'RESET', 'F0', '2', true);
        R += S.RunCell('One F', 'RESET', 'F0', 'E', true);
        R += S.RunCell('One F', 'RESET', 'F1', '1', true);
        R += S.RunCell('One F', 'RESET', 'F1', '2', true);
        R += S.RunCell('One F', 'RESET', 'F1', 'E', true);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;AGE=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F01=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F0E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F11=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;F1E=10  A!20  B!30  C~a10 a20 a30 o30~10 20 30;;');
    end;

    [Test]
    procedure Fixed_DELOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DELOWN', 'AG', '1', false);
        R += S.RunCell('One F', 'DELOWN', 'AG', '2', false);
        R += S.RunCell('One F', 'DELOWN', 'AG', 'E', false);
        R += S.RunCell('One F', 'DELOWN', 'F0', '1', false);
        R += S.RunCell('One F', 'DELOWN', 'F0', '2', false);
        R += S.RunCell('One F', 'DELOWN', 'F0', 'E', false);
        R += S.RunCell('One F', 'DELOWN', 'F1', '1', false);
        R += S.RunCell('One F', 'DELOWN', 'F1', '2', false);
        R += S.RunCell('One F', 'DELOWN', 'F1', 'E', false);
        Check(R, 'AG1=10  A!20  B!30  C~a10 a20 a30 o30~20 30;;AG2=10  A!20  B!30  C~a10 a20 a30 o30~10 30;;AGE=10  A!20  B!30  C~a10 a20 a30 o30~;;F01=10  A!20  B!30  C~a10 a20 a30 o30~20 30;;F02=10  A!20  B!30  C~a10 a20 a30 o30~10 30;;F0E=10  A!20  B!30  C~a10 a20 a30 o30~;;F11=10  A!20  B!30  C~a10 a20 a30 o30~20 30;;F12=10  A!20  B!30  C~a10 a20 a30 o30~10 30;;F1E=10  A!20  B!30  C~a10 a20 a30 o30~;;');
    end;

    [Test]
    procedure Fixed_DEL20()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20', 'AG', '1', false);
        R += S.RunCell('One F', 'DEL20', 'F0', '1', false);
        R += S.RunCell('One F', 'DEL20', 'F1', '1', false);
        Check(R, 'AG1=10  A!30  C~a10 a30 o30~10 30;;F01=10  A!30  C~a10 a30 o30~10 30;;F11=10  A!30  C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+FOWN', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+FOWN', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+FOWN', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C~a10 a30 o30~10 30;;F0S=10  A!30  C~a10 a30 o30~10 30;;F1S=10  A!30  C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+FALL', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+FALL', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+FALL', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C~a10 a30 o30~10 30;;F0S=10  A!30  C~a10 a30 o30~10 30;;F1S=10  A!30  C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+HIGH', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+HIGH', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+HIGH', 'F1', 'S', false);
        Check(R, 'AGS=10  A!1030C~a10 a30 o1030~10 30;;F0S=10  A!1030C~a10 a30 o1030~10 30;;F1S=10  A!30  C~a10 a30 o1030~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+TO10', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+TO10', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+TO10', 'F1', 'S', false);
        Check(R, 'AGS=10  A!10  C!30  C~a10 a30 a30 o30~10 30;;F0S=10  A!10  C!30  C~a10 a30 a30 o30~10 30;;F1S=10  A!30  C!30  C~a10 a30 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+TO30', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+TO30', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+TO30', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C~a10 a30 o30~10 30;;F0S=10  A!30  C~a10 a30 o30~10 30;;F1S=10  A!30  C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+DESC', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+DESC', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+DESC', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;F0S=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;F1S=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+KEY', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+KEY', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+KEY', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;F0S=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;F1S=10  A!30  C!10  A~a10 a30 a10 o10~10 30;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+RENHIGH', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+RENHIGH', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+RENHIGH', 'F1', 'S', false);
        Check(R, 'AGS=10  A!1030C~a10 a30 o1030~10 1030;;F0S=10  A!1030C~a10 a30 o1030~10 1030;;F1S=10  A!30  C~a10 a30 o1030~10 1030;;');
    end;

    [Test]
    procedure Fixed_DEL20_Then_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'DEL20+MARK', 'AG', 'S', false);
        R += S.RunCell('One F', 'DEL20+MARK', 'F0', 'S', false);
        R += S.RunCell('One F', 'DEL20+MARK', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  C~a10 a30 o30~10 30;;F0S=10  A!30  C~a10 a30 o30~10 30;;F1S=10  A!30  C~a10 a30 o30~10 30;;');
    end;

    [Test]
    procedure Fixed_INS15()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15', 'AG', '1', false);
        R += S.RunCell('One F', 'INS15', 'F0', '1', false);
        R += S.RunCell('One F', 'INS15', 'F1', '1', false);
        Check(R, 'AG1=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;F01=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;F11=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+FOWN', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+FOWN', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+FOWN', 'F1', 'S', false);
        Check(R, 'AGS=10  A!15  M~a10 a15 o15~10 15 20 30;;F0S=10  A!15  M~a10 a15 o15~10 15 20 30;;F1S=10  A!15  M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+FALL', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+FALL', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+FALL', 'F1', 'S', false);
        Check(R, 'AGS=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;F0S=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;F1S=10  A!15  M!20  B!30  C~a10 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+HIGH', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+HIGH', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+HIGH', 'F1', 'S', false);
        Check(R, 'AGS=10  A!1015M~a10 a15 o1015~10 15 20 30;;F0S=10  A!1015M~a10 a15 o1015~10 15 20 30;;F1S=10  A!15  M~a10 a15 o1015~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+TO10', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+TO10', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+TO10', 'F1', 'S', false);
        Check(R, 'AGS=10  A!10  M!15  M!20  B!30  C~a10 a15 a15 a20 a30 o30~10 15 20 30;;F0S=10  A!10  M!15  M!20  B!30  C~a10 a15 a15 a20 a30 o30~10 15 20 30;;F1S=10  A!15  M!15  M!20  B!30  C~a10 a15 a15 a20 a30 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+TO30', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+TO30', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+TO30', 'F1', 'S', false);
        Check(R, 'AGS=10  A!30  M~a10 a15 o30~10 15 20 30;;F0S=10  A!30  M~a10 a15 o30~10 15 20 30;;F1S=10  A!15  M~a10 a15 o30~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+DESC', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+DESC', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+DESC', 'F1', 'S', false);
        Check(R, 'AGS=10  A!15  M!10  A~a10 a15 a10 o10~10 15 20 30;;F0S=10  A!15  M!10  A~a10 a15 a10 o10~10 15 20 30;;F1S=10  A!15  M!10  A~a10 a15 a10 o10~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+KEY', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+KEY', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+KEY', 'F1', 'S', false);
        Check(R, 'AGS=10  A!15  M~a10 a15 o15~10 15 20 30;;F0S=10  A!15  M~a10 a15 o15~10 15 20 30;;F1S=10  A!15  M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+RENHIGH', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+RENHIGH', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+RENHIGH', 'F1', 'S', false);
        Check(R, 'AGS=10  A!1015M~a10 a15 o1015~10 20 30 1015;;F0S=10  A!1015M~a10 a15 o1015~10 20 30 1015;;F1S=10  A!15  M~a10 a15 o1015~10 20 30 1015;;');
    end;

    [Test]
    procedure Fixed_INS15_Then_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('One F', 'INS15+MARK', 'AG', 'S', false);
        R += S.RunCell('One F', 'INS15+MARK', 'F0', 'S', false);
        R += S.RunCell('One F', 'INS15+MARK', 'F1', 'S', false);
        Check(R, 'AGS=10  A!15  M~a10 a15 o15~10 15 20 30;;F0S=10  A!15  M~a10 a15 o15~10 15 20 30;;F1S=10  A!15  M~a10 a15 o15~10 15 20 30;;');
    end;

    [Test]
    procedure FixedOnce_NONE()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'NONE', 'AG', '1', false);
        R += S.RunCell('Once F', 'NONE', 'F0', '1', false);
        R += S.RunCell('Once F', 'NONE', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~10 20 30;;F01=10  A~a10 o20~10 20 30;;F11=10  A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_HIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'HIGH', 'AG', '1', false);
        R += S.RunCell('Once F', 'HIGH', 'F0', '1', false);
        R += S.RunCell('Once F', 'HIGH', 'F1', '1', false);
        Check(R, 'AG1=1010A~a10 o1010~10 20 30;;F01=1010A~a10 o1010~10 20 30;;F11=10  A~a10 o1010~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_ZERO()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'ZERO', 'AG', '1', false);
        R += S.RunCell('Once F', 'ZERO', 'F0', '1', false);
        R += S.RunCell('Once F', 'ZERO', 'F1', '1', false);
        Check(R, 'AG1=0   A~a10 o10~10 20 30;;F01=0   A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_TO10()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'TO10', 'AG', '1', false);
        R += S.RunCell('Once F', 'TO10', 'F0', '1', false);
        R += S.RunCell('Once F', 'TO10', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~10 20 30;;F01=10  A~a10 o20~10 20 30;;F11=10  A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_TO30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'TO30', 'AG', '1', false);
        R += S.RunCell('Once F', 'TO30', 'F0', '1', false);
        R += S.RunCell('Once F', 'TO30', 'F1', '1', false);
        Check(R, 'AG1=30  A~a10 o30~10 20 30;;F01=30  A~a10 o30~10 20 30;;F11=10  A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_RENHIGH()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'RENHIGH', 'AG', '1', false);
        R += S.RunCell('Once F', 'RENHIGH', 'F0', '1', false);
        R += S.RunCell('Once F', 'RENHIGH', 'F1', '1', false);
        Check(R, 'AG1=1010A~a10 o1010~20 30 1010;;F01=1010A~a10 o1010~20 30 1010;;F11=10  A~a10 o1010~20 30 1010;;');
    end;

    [Test]
    procedure FixedOnce_RENMID()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'RENMID', 'AG', '1', false);
        R += S.RunCell('Once F', 'RENMID', 'F0', '1', false);
        R += S.RunCell('Once F', 'RENMID', 'F1', '1', false);
        Check(R, 'AG1=25  A~a10 o30~20 25 30;;F01=25  A~a10 o30~20 25 30;;F11=10  A~a10 o30~20 25 30;;');
    end;

    [Test]
    procedure FixedOnce_RESET()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'RESET', 'AG', '1', false);
        R += S.RunCell('Once F', 'RESET', 'F0', '1', false);
        R += S.RunCell('Once F', 'RESET', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~10 20 30;;F01=10  A~a10 o20~10 20 30;;F11=10  A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_KEY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'KEY', 'AG', '1', false);
        R += S.RunCell('Once F', 'KEY', 'F0', '1', false);
        R += S.RunCell('Once F', 'KEY', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_DESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'DESC', 'AG', '1', false);
        R += S.RunCell('Once F', 'DESC', 'F0', '1', false);
        R += S.RunCell('Once F', 'DESC', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_KEYDESC()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'KEYDESC', 'AG', '1', false);
        R += S.RunCell('Once F', 'KEYDESC', 'F0', '1', false);
        R += S.RunCell('Once F', 'KEYDESC', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o30~10 20 30;;F01=10  A~a10 o30~10 20 30;;F11=10  A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_FOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'FOWN', 'AG', '1', false);
        R += S.RunCell('Once F', 'FOWN', 'F0', '1', false);
        R += S.RunCell('Once F', 'FOWN', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_F30()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'F30', 'AG', '1', false);
        R += S.RunCell('Once F', 'F30', 'F0', '1', false);
        R += S.RunCell('Once F', 'F30', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o30~10 20 30;;F01=10  A~a10 o30~10 20 30;;F11=10  A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_FNOT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'FNOT', 'AG', '1', false);
        R += S.RunCell('Once F', 'FNOT', 'F0', '1', false);
        R += S.RunCell('Once F', 'FNOT', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o30~10 20 30;;F01=10  A~a10 o30~10 20 30;;F11=10  A~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_FALL()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'FALL', 'AG', '1', false);
        R += S.RunCell('Once F', 'FALL', 'F0', '1', false);
        R += S.RunCell('Once F', 'FALL', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~10 20 30;;F01=10  A~a10 o20~10 20 30;;F11=10  A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_MARK()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'MARK', 'AG', '1', false);
        R += S.RunCell('Once F', 'MARK', 'F0', '1', false);
        R += S.RunCell('Once F', 'MARK', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o10~10 20 30;;F01=10  A~a10 o10~10 20 30;;F11=10  A~a10 o10~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_NEXT()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'NEXT', 'AG', '1', false);
        R += S.RunCell('Once F', 'NEXT', 'F0', '1', false);
        R += S.RunCell('Once F', 'NEXT', 'F1', '1', false);
        Check(R, 'AG1=20  B~a10 o30~10 20 30;;F01=20  B~a10 o30~10 20 30;;F11=10  B~a10 o30~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_COMPANY()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'COMPANY', 'AG', '1', false);
        R += S.RunCell('Once F', 'COMPANY', 'F0', '1', false);
        R += S.RunCell('Once F', 'COMPANY', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~10 20 30;;F01=10  A~a10 o20~10 20 30;;F11=10  A~a10 o20~10 20 30;;');
    end;

    [Test]
    procedure FixedOnce_DELOWN()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'DELOWN', 'AG', '1', false);
        R += S.RunCell('Once F', 'DELOWN', 'F0', '1', false);
        R += S.RunCell('Once F', 'DELOWN', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o20~20 30;;F01=10  A~a10 o20~20 30;;F11=10  A~a10 o20~20 30;;');
    end;

    [Test]
    procedure FixedOnce_DEL20()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'DEL20', 'AG', '1', false);
        R += S.RunCell('Once F', 'DEL20', 'F0', '1', false);
        R += S.RunCell('Once F', 'DEL20', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o30~10 30;;F01=10  A~a10 o30~10 30;;F11=10  A~a10 o30~10 30;;');
    end;

    [Test]
    procedure FixedOnce_INS15()
    var
        S: Codeunit "XTF State";
        R: Text;
    begin
        R += S.RunCell('Once F', 'INS15', 'AG', '1', false);
        R += S.RunCell('Once F', 'INS15', 'F0', '1', false);
        R += S.RunCell('Once F', 'INS15', 'F1', '1', false);
        Check(R, 'AG1=10  A~a10 o15~10 15 20 30;;F01=10  A~a10 o15~10 15 20 30;;F11=10  A~a10 o15~10 15 20 30;;');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

// Text exports whose triggers write the record of the table element they run on: the same ports as VariableText and as FixedText.
xmlport 78970 "XTF Variable One"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>'; FieldSeparator = ','; RecordSeparator = '!'; TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTF Row")
            {
                MinOccurs = Zero;
                fieldelement(H0; H.Id)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F0') then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(H1; H.Name)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F1') then
                            currXMLport.Quit();
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    if S.Get(H, 'AG') then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTF State";
}

xmlport 78971 "XTF Fixed One"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '!'; TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTF Row")
            {
                MinOccurs = Zero;
                fieldelement(H0; H.Id)
                {
                    Width = 4;
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F0') then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(H1; H.Name)
                {
                    Width = 1;
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F1') then
                            currXMLport.Quit();
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    if S.Get(H, 'AG') then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTF State";
}

xmlport 78972 "XTF Variable Once"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>'; FieldSeparator = ','; RecordSeparator = '!'; TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTF Row")
            {
                MinOccurs = Zero;
                MaxOccurs = Once;
                fieldelement(H0; H.Id)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F0') then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(H1; H.Name)
                {
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F1') then
                            currXMLport.Quit();
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    if S.Get(H, 'AG') then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTF State";
}

xmlport 78973 "XTF Fixed Once"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '!'; TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "XTF Row")
            {
                MinOccurs = Zero;
                MaxOccurs = Once;
                fieldelement(H0; H.Id)
                {
                    Width = 4;
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F0') then
                            currXMLport.Quit();
                    end;
                }
                fieldelement(H1; H.Name)
                {
                    Width = 1;
                    trigger OnBeforePassField()
                    begin
                        if S.Field(H, 'F1') then
                            currXMLport.Quit();
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    if S.Get(H, 'AG') then
                        currXMLport.Break();
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Post(H);
    end;

    var
        S: Codeunit "XTF State";
}

// Support objects of the "XTF" ports.
table 78966 "XTF Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[10]) { }
        field(3; Other; Integer) { }
        field(4; Parent; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Other) { }
    }
}

codeunit 78967 "XTF State"
{
    SingleInstance = true;

    var
        Port: Text;
        Action: Text;
        Place: Text;
        Turn: Text;
        Log: Text;
        Data: Text;
        Records: Integer;
        LineRecords: Integer;
        Calls: Integer;
        Filtered: Boolean;

    // Turn: 1, 2 = that record, E = every record, S = the first action of "A+B" at record 1 and the second one at record 2.
    procedure RunCell(NewPort: Text; NewAction: Text; NewPlace: Text; NewTurn: Text; WithView: Boolean): Text
    var
        Row: Record "XTF Row";
        Ids: Text;
    begin
        Port := NewPort;
        Action := NewAction;
        Place := NewPlace;
        Turn := NewTurn;
        Filtered := WithView;
        Log := '';
        Data := '';
        Records := 0;
        LineRecords := 0;
        Calls := 0;
        Row.DeleteAll();
        AddRow(10, 'A', 3);
        AddRow(20, 'B', 1);
        AddRow(30, 'C', 2);
        Commit();
        if not Codeunit.Run(Codeunit::"XTF Run") then
            Data := 'ERR ' + CopyStr(GetLastErrorText(), 1, 120);
        Row.Reset();
        if Row.FindSet() then
            repeat
                Ids += Format(Row.Id) + ' ';
            until Row.Next() = 0;
        exit(Place + Turn + '=' + Data + '~' + Log + '~' + Ids.TrimEnd() + ';;');
    end;

    local procedure AddRow(Id: Integer; Name: Text; Other: Integer)
    var
        Row: Record "XTF Row";
    begin
        Row.Id := Id;
        Row.Name := CopyStr(Name, 1, 10);
        Row.Other := Other;
        Row.Insert();
    end;

    procedure PortName(): Text
    begin
        exit(Port);
    end;

    procedure WithView(): Boolean
    begin
        exit(Filtered);
    end;

    procedure SetData(D: Text)
    begin
        Data := D;
    end;

    procedure Get(var R: Record "XTF Row"; Here: Text): Boolean
    begin
        Records += 1;
        Log += 'a' + Format(R.Id, 0, 9) + ' ';
        if Records + LineRecords > 12 then
            exit(true);
        Act(Here, R);
    end;

    procedure Field(var R: Record "XTF Row"; Here: Text): Boolean
    begin
        Calls += 1;
        if Calls > 60 then
            exit(true);
        Act(Here, R);
    end;

    procedure Post(var R: Record "XTF Row")
    begin
        Log += 'o' + Format(R.Id, 0, 9);
    end;

    local procedure Act(Here: Text; var R: Record "XTF Row")
    begin
        if Here <> Place then
            exit;
        case Turn of
            'S':
                if Records <= 2 then
                    Write(Action.Split('+').Get(Records), R);
            'E', Format(Records):
                Write(Action, R);
        end;
    end;

    local procedure Write(What: Text; var R: Record "XTF Row")
    var
        Other: Record "XTF Row";
    begin
        case What of
            'HIGH':
                R.Id := R.Id + 1000;
            'ZERO':
                R.Id := 0;
            'TO10':
                R.Id := 10;
            'TO30':
                R.Id := 30;
            'RENHIGH':
                R.Rename(R.Id + 1000);
            'RENMID':
                R.Rename(25);
            'RESET':
                R.Reset();
            'KEY':
                R.SetCurrentKey(Other);
            'DESC':
                R.SetAscending(Id, false);
            'KEYDESC':
                begin
                    R.SetCurrentKey(Other);
                    R.SetAscending(Other, false);
                end;
            'FOWN':
                R.SetRange(Id, R.Id);
            'F30':
                R.SetRange(Id, 30);
            'FNOT':
                R.SetFilter(Id, '<>20');
            'FALL':
                R.SetFilter(Id, '<>999');
            'MARK':
                begin
                    R.Mark(true);
                    R.MarkedOnly(true);
                end;
            'NEXT':
                if R.Next() = 0 then;
            'COMPANY':
                R.ChangeCompany(CompanyName());
            'DELOWN':
                R.Delete();
            'DEL20':
                begin
                    Other.Get(20);
                    Other.Delete();
                end;
            'INS15':
                AddRow(15, 'M', 4);
        end;
    end;
}

codeunit 78968 "XTF Run"
{
    trigger OnRun()
    var
        S: Codeunit "XTF State";
        H: Record "XTF Row";
        TempBlob: Codeunit "Temp Blob";
        OneV: XmlPort "XTF Variable One";
        OneF: XmlPort "XTF Fixed One";
        OnceV: XmlPort "XTF Variable Once";
        OnceF: XmlPort "XTF Fixed Once";
        OutS: OutStream;
        InS: InStream;
        Data: Text;
    begin
        H.SetRange(Id, 10, 20);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        case S.PortName() of
            'One V':
                begin
                    if S.WithView() then
                        OneV.SetTableView(H);
                    OneV.SetDestination(OutS);
                    OneV.Export();
                end;
            'One F':
                begin
                    if S.WithView() then
                        OneF.SetTableView(H);
                    OneF.SetDestination(OutS);
                    OneF.Export();
                end;
            'Once V':
                begin
                    if S.WithView() then
                        OnceV.SetTableView(H);
                    OnceV.SetDestination(OutS);
                    OnceV.Export();
                end;
            'Once F':
                begin
                    if S.WithView() then
                        OnceF.SetTableView(H);
                    OnceF.SetDestination(OutS);
                    OnceF.Export();
                end;
        end;
        if TempBlob.HasValue() then begin
            TempBlob.CreateInStream(InS, TextEncoding::UTF8);
            InS.Read(Data);
        end;
        S.SetData(Data);
    end;
}
