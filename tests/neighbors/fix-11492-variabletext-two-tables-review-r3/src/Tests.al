// The expected strings are what BC 28.5 gave on a standalone app for the same cells (place, turn, export, trigger order, table Ids).
codeunit 78965 "NB XW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Text_NONE()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'NONE', 'AG', 'E', false), 'AGE=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Text_NONE_View()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'NONE', 'AG', 'E', true), 'AGE=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
    end;

    [Test]
    procedure Text_HIGH()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'HIGH', 'AG', '1', false), 'AG1=1010,A~p a10 f0:1010 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'AG', '2', false), 'AG2=10,A!1020,B~p a10 f0:10 f1:10 a20 f0:1020 f1:1020 o1020~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'AG', 'E', false), 'AGE=1010,A~p a10 f0:1010 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F0', '1', false), 'F01=1010,A~p a10 f0:10 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F0', '2', false), 'F02=10,A!1020,B~p a10 f0:10 f1:10 a20 f0:20 f1:1020 o1020~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F0', 'E', false), 'F0E=1010,A~p a10 f0:10 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F1', '1', false), 'F11=10,A~p a10 f0:10 f1:10 o1010~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F1', '2', false), 'F12=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o1020~10 20 30;;');
        Check(S.RunCell(false, 'HIGH', 'F1', 'E', false), 'F1E=10,A~p a10 f0:10 f1:10 o1010~10 20 30;;');
    end;

    [Test]
    procedure Text_ZERO()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'ZERO', 'AG', '1', false), 'AG1=0,A!10,A!20,B!30,C~p a10 f0:0 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'AG', '2', false), 'AG2=10,A!0,B!10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:0 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'AG', 'E', false), 'AGE=0,A!0,A!0,A!0,A!0,A!0,A~p a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 o10~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F0', '1', false), 'F01=0,A!10,A!20,B!30,C~p a10 f0:10 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F0', '2', false), 'F02=10,A!0,B!10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F0', 'E', false), 'F0E=0,A!0,A!0,A!0,A!0,A!0,A~p a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 o10~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F1', '1', false), 'F11=10,A!10,A!20,B!30,C~p a10 f0:10 f1:10 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F1', '2', false), 'F12=10,A!20,B!10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'ZERO', 'F1', 'E', false), 'F1E=10,A!10,A!10,A!10,A!10,A!10,A~p a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Text_TO10()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'TO10', 'AG', '1', false), 'AG1=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'AG', '2', false), 'AG2=10,A!10,B!20,B!30,C~p a10 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'AG', 'E', false), 'AGE=10,A!10,B!10,B!10,B!10,B!10,B~p a10 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 o20~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F0', '1', false), 'F01=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F0', '2', false), 'F02=10,A!10,B!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F0', 'E', false), 'F0E=10,A!10,B!10,B!10,B!10,B!10,B~p a10 f0:10 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 o20~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F1', '1', false), 'F11=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F1', '2', false), 'F12=10,A!20,B!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO10', 'F1', 'E', false), 'F1E=10,A!20,B!20,B!20,B!20,B!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 o20~10 20 30;;');
    end;

    [Test]
    procedure Text_TO30()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'TO30', 'AG', '1', false), 'AG1=30,A~p a10 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'AG', '2', false), 'AG2=10,A!30,B~p a10 f0:10 f1:10 a20 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'AG', 'E', false), 'AGE=30,A~p a10 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F0', '1', false), 'F01=30,A~p a10 f0:10 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F0', '2', false), 'F02=10,A!30,B~p a10 f0:10 f1:10 a20 f0:20 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F0', 'E', false), 'F0E=30,A~p a10 f0:10 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F1', '1', false), 'F11=10,A~p a10 f0:10 f1:10 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F1', '2', false), 'F12=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o30~10 20 30;;');
        Check(S.RunCell(false, 'TO30', 'F1', 'E', false), 'F1E=10,A~p a10 f0:10 f1:10 o30~10 20 30;;');
    end;

    [Test]
    procedure Text_RENHIGH()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'RENHIGH', 'AG', '1', false), 'AG1=1010,A~p a10 f0:1010 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(false, 'RENHIGH', 'AG', '2', false), 'AG2=10,A!1020,B~p a10 f0:10 f1:10 a20 f0:1020 f1:1020 o1020~10 30 1020;;');
        Check(S.RunCell(false, 'RENHIGH', 'AG', 'E', false), 'AGE=1010,A~p a10 f0:1010 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(false, 'RENHIGH', 'F0', '1', false), 'F01=1010,A~p a10 f0:10 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(false, 'RENHIGH', 'F0', '2', false), 'F02=10,A!1020,B~p a10 f0:10 f1:10 a20 f0:20 f1:1020 o1020~10 30 1020;;');
        Check(S.RunCell(false, 'RENHIGH', 'F0', 'E', false), 'F0E=1010,A~p a10 f0:10 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(false, 'RENHIGH', 'F1', '1', false), 'F11=10,A~p a10 f0:10 f1:10 o1010~20 30 1010;;');
        Check(S.RunCell(false, 'RENHIGH', 'F1', '2', false), 'F12=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o1020~10 30 1020;;');
        Check(S.RunCell(false, 'RENHIGH', 'F1', 'E', false), 'F1E=10,A~p a10 f0:10 f1:10 o1010~20 30 1010;;');
    end;

    [Test]
    procedure Text_RENMID()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'RENMID', 'AG', '1', false), 'AG1=25,A!30,C~p a10 f0:25 f1:25 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'AG', '2', false), 'AG2=10,A!25,B!30,C~p a10 f0:10 f1:10 a20 f0:25 f1:25 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'AG', 'E', false), 'AGE=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:25 f1:25 a30 ~10 20 30;;');
        Check(S.RunCell(false, 'RENMID', 'F0', '1', false), 'F01=25,A!30,C~p a10 f0:10 f1:25 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'F0', '2', false), 'F02=10,A!25,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:25 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'F0', 'E', false), 'F0E=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:10 f1:25 a30 f0:30 ~10 20 30;;');
        Check(S.RunCell(false, 'RENMID', 'F1', '1', false), 'F11=10,A!30,C~p a10 f0:10 f1:10 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'F1', '2', false), 'F12=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(false, 'RENMID', 'F1', 'E', false), 'F1E=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:10 f1:10 a30 f0:30 f1:30 ~10 20 30;;');
    end;

    [Test]
    procedure Text_RESET()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'RESET', 'AG', '1', false), 'AG1=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'AG', '2', false), 'AG2=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'AG', 'E', false), 'AGE=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', '1', false), 'F01=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', '2', false), 'F02=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', 'E', false), 'F0E=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', '1', false), 'F11=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', '2', false), 'F12=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', 'E', false), 'F1E=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Text_RESET_View()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'RESET', 'AG', '1', true), 'AG1=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'AG', '2', true), 'AG2=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'AG', 'E', true), 'AGE=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', '1', true), 'F01=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', '2', true), 'F02=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F0', 'E', true), 'F0E=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', '1', true), 'F11=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', '2', true), 'F12=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(false, 'RESET', 'F1', 'E', true), 'F1E=10,A!20,B!30,C~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Text_KEY()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'KEY', 'AG', '1', false), 'AG1=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'AG', '2', false), 'AG2=10,A!20,B!30,C!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'AG', 'E', false), 'AGE=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F0', '1', false), 'F01=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F0', '2', false), 'F02=10,A!20,B!30,C!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F0', 'E', false), 'F0E=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F1', '1', false), 'F11=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F1', '2', false), 'F12=10,A!20,B!30,C!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'KEY', 'F1', 'E', false), 'F1E=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
    end;

    [Test]
    procedure Text_DESC()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'DESC', 'AG', '1', false), 'AG1=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'AG', '2', false), 'AG2=10,A!20,B!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'AG', 'E', false), 'AGE=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F0', '1', false), 'F01=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F0', '2', false), 'F02=10,A!20,B!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F0', 'E', false), 'F0E=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F1', '1', false), 'F11=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F1', '2', false), 'F12=10,A!20,B!10,A~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(false, 'DESC', 'F1', 'E', false), 'F1E=10,A~p a10 f0:10 f1:10 o10~10 20 30;;');
    end;

    [Test]
    procedure Text_KEYDESC()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(false, 'KEYDESC', 'AG', '1', false), 'AG1=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'AG', '2', false), 'AG2=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'AG', 'E', false), 'AGE=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F0', '1', false), 'F01=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F0', '2', false), 'F02=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F0', 'E', false), 'F0E=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F1', '1', false), 'F11=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F1', '2', false), 'F12=10,A!20,B~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(false, 'KEYDESC', 'F1', 'E', false), 'F1E=10,A!30,C!20,B~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
    end;

    [Test]
    procedure Xml_NONE()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'NONE', 'AG', 'E', false), 'AGE=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Xml_NONE_View()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'NONE', 'AG', 'E', true), 'AGE=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
    end;

    [Test]
    procedure Xml_HIGH()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'HIGH', 'AG', '1', false), 'AG1=[1010,A]~p a10 f0:1010 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'AG', '2', false), 'AG2=[10,A][1020,B]~p a10 f0:10 f1:10 a20 f0:1020 f1:1020 o1020~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'AG', 'E', false), 'AGE=[1010,A]~p a10 f0:1010 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F0', '1', false), 'F01=[1010,A]~p a10 f0:10 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F0', '2', false), 'F02=[10,A][1020,B]~p a10 f0:10 f1:10 a20 f0:20 f1:1020 o1020~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F0', 'E', false), 'F0E=[1010,A]~p a10 f0:10 f1:1010 o1010~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F1', '1', false), 'F11=[10,A]~p a10 f0:10 f1:10 o1010~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F1', '2', false), 'F12=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o1020~10 20 30;;');
        Check(S.RunCell(true, 'HIGH', 'F1', 'E', false), 'F1E=[10,A]~p a10 f0:10 f1:10 o1010~10 20 30;;');
    end;

    [Test]
    procedure Xml_ZERO()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'ZERO', 'AG', '1', false), 'AG1=[0,A][10,A][20,B][30,C]~p a10 f0:0 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'AG', '2', false), 'AG2=[10,A][0,B][10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:0 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'AG', 'E', false), 'AGE=[0,A][0,A][0,A][0,A][0,A][0,A]~p a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 f0:0 f1:0 a10 o10~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F0', '1', false), 'F01=[0,A][10,A][20,B][30,C]~p a10 f0:10 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F0', '2', false), 'F02=[10,A][0,B][10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:0 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F0', 'E', false), 'F0E=[0,A][0,A][0,A][0,A][0,A][0,A]~p a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 f0:10 f1:0 a10 o10~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F1', '1', false), 'F11=[10,A][10,A][20,B][30,C]~p a10 f0:10 f1:10 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F1', '2', false), 'F12=[10,A][20,B][10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'ZERO', 'F1', 'E', false), 'F1E=[10,A][10,A][10,A][10,A][10,A][10,A]~p a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 f0:10 f1:10 a10 o10~10 20 30;;');
    end;

    [Test]
    procedure Xml_TO10()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'TO10', 'AG', '1', false), 'AG1=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'AG', '2', false), 'AG2=[10,A][10,B][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'AG', 'E', false), 'AGE=[10,A][10,B][10,B][10,B][10,B][10,B]~p a10 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 f0:10 f1:10 a20 o20~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F0', '1', false), 'F01=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F0', '2', false), 'F02=[10,A][10,B][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F0', 'E', false), 'F0E=[10,A][10,B][10,B][10,B][10,B][10,B]~p a10 f0:10 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 f0:20 f1:10 a20 o20~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F1', '1', false), 'F11=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F1', '2', false), 'F12=[10,A][20,B][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO10', 'F1', 'E', false), 'F1E=[10,A][20,B][20,B][20,B][20,B][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 f0:20 f1:20 a20 o20~10 20 30;;');
    end;

    [Test]
    procedure Xml_TO30()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'TO30', 'AG', '1', false), 'AG1=[30,A]~p a10 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'AG', '2', false), 'AG2=[10,A][30,B]~p a10 f0:10 f1:10 a20 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'AG', 'E', false), 'AGE=[30,A]~p a10 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F0', '1', false), 'F01=[30,A]~p a10 f0:10 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F0', '2', false), 'F02=[10,A][30,B]~p a10 f0:10 f1:10 a20 f0:20 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F0', 'E', false), 'F0E=[30,A]~p a10 f0:10 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F1', '1', false), 'F11=[10,A]~p a10 f0:10 f1:10 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F1', '2', false), 'F12=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o30~10 20 30;;');
        Check(S.RunCell(true, 'TO30', 'F1', 'E', false), 'F1E=[10,A]~p a10 f0:10 f1:10 o30~10 20 30;;');
    end;

    [Test]
    procedure Xml_RENHIGH()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'RENHIGH', 'AG', '1', false), 'AG1=[1010,A]~p a10 f0:1010 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(true, 'RENHIGH', 'AG', '2', false), 'AG2=[10,A][1020,B]~p a10 f0:10 f1:10 a20 f0:1020 f1:1020 o1020~10 30 1020;;');
        Check(S.RunCell(true, 'RENHIGH', 'AG', 'E', false), 'AGE=[1010,A]~p a10 f0:1010 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(true, 'RENHIGH', 'F0', '1', false), 'F01=[1010,A]~p a10 f0:10 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(true, 'RENHIGH', 'F0', '2', false), 'F02=[10,A][1020,B]~p a10 f0:10 f1:10 a20 f0:20 f1:1020 o1020~10 30 1020;;');
        Check(S.RunCell(true, 'RENHIGH', 'F0', 'E', false), 'F0E=[1010,A]~p a10 f0:10 f1:1010 o1010~20 30 1010;;');
        Check(S.RunCell(true, 'RENHIGH', 'F1', '1', false), 'F11=[10,A]~p a10 f0:10 f1:10 o1010~20 30 1010;;');
        Check(S.RunCell(true, 'RENHIGH', 'F1', '2', false), 'F12=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o1020~10 30 1020;;');
        Check(S.RunCell(true, 'RENHIGH', 'F1', 'E', false), 'F1E=[10,A]~p a10 f0:10 f1:10 o1010~20 30 1010;;');
    end;

    [Test]
    procedure Xml_RENMID()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'RENMID', 'AG', '1', false), 'AG1=[25,A][30,C]~p a10 f0:25 f1:25 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'AG', '2', false), 'AG2=[10,A][25,B][30,C]~p a10 f0:10 f1:10 a20 f0:25 f1:25 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'AG', 'E', false), 'AGE=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:25 f1:25 a30 ~10 20 30;;');
        Check(S.RunCell(true, 'RENMID', 'F0', '1', false), 'F01=[25,A][30,C]~p a10 f0:10 f1:25 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'F0', '2', false), 'F02=[10,A][25,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:25 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'F0', 'E', false), 'F0E=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:10 f1:25 a30 f0:30 ~10 20 30;;');
        Check(S.RunCell(true, 'RENMID', 'F1', '1', false), 'F11=[10,A][30,C]~p a10 f0:10 f1:10 a30 f0:30 f1:30 o30~20 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'F1', '2', false), 'F12=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 25 30;;');
        Check(S.RunCell(true, 'RENMID', 'F1', 'E', false), 'F1E=ERR The record in table XTS WHead already exists. Identification fields and values: Id=''25''~p a10 f0:10 f1:10 a30 f0:30 f1:30 ~10 20 30;;');
    end;

    [Test]
    procedure Xml_RESET()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'RESET', 'AG', '1', false), 'AG1=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'AG', '2', false), 'AG2=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'AG', 'E', false), 'AGE=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', '1', false), 'F01=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', '2', false), 'F02=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', 'E', false), 'F0E=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', '1', false), 'F11=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', '2', false), 'F12=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', 'E', false), 'F1E=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Xml_RESET_View()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'RESET', 'AG', '1', true), 'AG1=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'AG', '2', true), 'AG2=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'AG', 'E', true), 'AGE=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', '1', true), 'F01=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', '2', true), 'F02=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F0', 'E', true), 'F0E=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', '1', true), 'F11=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', '2', true), 'F12=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
        Check(S.RunCell(true, 'RESET', 'F1', 'E', true), 'F1E=[10,A][20,B][30,C]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 o30~10 20 30;;');
    end;

    [Test]
    procedure Xml_KEY()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'KEY', 'AG', '1', false), 'AG1=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'AG', '2', false), 'AG2=[10,A][20,B][30,C][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'AG', 'E', false), 'AGE=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F0', '1', false), 'F01=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F0', '2', false), 'F02=[10,A][20,B][30,C][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F0', 'E', false), 'F0E=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F1', '1', false), 'F11=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F1', '2', false), 'F12=[10,A][20,B][30,C][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a30 f0:30 f1:30 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'KEY', 'F1', 'E', false), 'F1E=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
    end;

    [Test]
    procedure Xml_DESC()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'DESC', 'AG', '1', false), 'AG1=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'AG', '2', false), 'AG2=[10,A][20,B][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'AG', 'E', false), 'AGE=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F0', '1', false), 'F01=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F0', '2', false), 'F02=[10,A][20,B][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F0', 'E', false), 'F0E=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F1', '1', false), 'F11=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F1', '2', false), 'F12=[10,A][20,B][10,A]~p a10 f0:10 f1:10 a20 f0:20 f1:20 a10 f0:10 f1:10 o10~10 20 30;;');
        Check(S.RunCell(true, 'DESC', 'F1', 'E', false), 'F1E=[10,A]~p a10 f0:10 f1:10 o10~10 20 30;;');
    end;

    [Test]
    procedure Xml_KEYDESC()
    var
        S: Codeunit "XTSW State";
    begin
        Check(S.RunCell(true, 'KEYDESC', 'AG', '1', false), 'AG1=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'AG', '2', false), 'AG2=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'AG', 'E', false), 'AGE=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F0', '1', false), 'F01=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F0', '2', false), 'F02=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F0', 'E', false), 'F0E=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F1', '1', false), 'F11=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F1', '2', false), 'F12=[10,A][20,B]~p a10 f0:10 f1:10 a20 f0:20 f1:20 o20~10 20 30;;');
        Check(S.RunCell(true, 'KEYDESC', 'F1', 'E', false), 'F1E=[10,A][30,C][20,B]~p a10 f0:10 f1:10 a30 f0:30 f1:30 a20 f0:20 f1:20 o20~10 20 30;;');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1 BC %2', Got, Expected);
    end;
}
