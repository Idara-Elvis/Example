create or replace PACKAGE BODY PK_CUS_ACCOUNTS AS   
--  
  /* Package Variables */ 
  -- 
  pv_rec_e ACCOUNTS%ROWTYPE; 
  -- 
  PROCEDURE PR_VALIDATE (pi_key IN OUT ACCOUNTS%ROWTYPE) IS  
	--  
	BEGIN 
        pv_rec_e := NULL; 
        pv_rec_e := pi_key;
        IF pv_rec_e.acct_nme is null then 
            raise_application_error(-20001,'Account Name is required'); 
        elsif pv_rec_e.acct_typ is null then  
            raise_application_error(-20001,'Account Type is required'); 
        elsif pv_rec_e.date_opened is null then  
            raise_application_error(-20001,'Date Opened is required'); 
        elsif pv_rec_e.cus_k is null then  
            raise_application_error(-20001,'Customer ID. is required'); 
        end if; 
    END PR_VALIDATE; 
--  
  -- Check if record change number is same i.e. record has not been altered by another user 
  FUNCTION fn_same_cn (pi_key IN NUMBER, pi_cn IN NUMBER) RETURN BOOLEAN IS 
    -- 
    v_return  BOOLEAN := FALSE; 
    v_cn      NUMBER  := 0; 
    -- 
    CURSOR c_change_num IS 
    SELECT c_n  
    FROM   ACCOUNTS 
    WHERE  ROW_KEY = pi_key; 
    -- 
  BEGIN 
    -- 
    OPEN  c_change_num; 
    FETCH c_change_num INTO v_cn; 
    CLOSE c_change_num; 
    -- 
    IF v_cn = pi_cn THEN 
       v_return := TRUE; 
    END IF; 
    -- 
    RETURN v_return; 
    -- 
  END fn_same_cn; 
-- 
	PROCEDURE PR_INS_NEW (pi_key IN OUT ACCOUNTS%ROWTYPE) IS  
	--  
	BEGIN  
        pv_rec_e := pi_key;         
        -- 
        IF NVL(pv_rec_e.row_key,0) = 0 THEN -- NEW 
        --   
        pv_rec_e.c_n           := 1;   
        pv_rec_e.appr_stat_dm  := '0';       
        pv_rec_e.appr_stat_dsc := 'Pending'; 
        pv_rec_e.row_key       := USER_SEQCE.NEXTVAL;  
        pv_rec_e.acct_bal      := NVL(pv_rec_e.acct_bal,0);
        --pv_rec_e.CUS_ID      := ID_SEQCE.NEXTVAL; 
        --pv_rec_e.MY_CD       := fn_get_random;  
        -- 
        PR_VALIDATE(pi_key => pv_rec_e); 
		INSERT INTO ACCOUNTS VALUES pv_rec_e;  
	    COMMIT;	  
        pi_key.row_key := pv_rec_e.row_key; 
        END IF; 
	--  
	END  PR_INS_NEW;  
--  
--  
PROCEDURE PR_UPD_ACC(pi_upd in ACCOUNTS%ROWTYPE) IS  
----update records in ACCOUNTS  
		v_rec  ACCOUNTS%ROWTYPE;  
		v_idx  ACCOUNTS.CUS_K%type;
        v_upd  ACCOUNTS%ROWTYPE;
	begin
    v_upd := NULL;
    v_upd := pi_upd;
	--Select the particular row to be updated
    begin  
		select *  
		into   v_rec  
		from   ACCOUNTS  
		where  ROW_KEY = pi_upd.ROW_KEY;      
    exception  
        when no_data_found then  
          null;  
    end;
    --
	--Check whether the row to be updated exists in the table  
		if v_rec.ROW_KEY is not null then    ----we have record
        PR_VALIDATE(pi_key => v_upd);
			begin  
					select CUS_K   
					into   v_idx  
					from   ACCOUNTS  
					where  CUS_K = pi_upd.CUS_K  
					and    ROW_KEY != pi_upd.ROW_KEY;			  
			exception  
				when no_data_found then  
				null;  
			end;  
					----  
						if v_idx is null then ------ unique index not violated 
                            -- 
                            IF pi_upd.C_N is null then 
                                raise_application_error(-20001,'C_N'); 
                            END IF; 
                            IF fn_same_cn (pi_key => pi_upd.ROW_KEY, pi_cn => pi_upd.c_n) THEN 
                            -- 
                                IF pi_upd.appr_stat_dm = '0' THEN 
                                -- 
        							v_rec.C_N   			:= pi_upd.C_N + 1;--NVL(pi_upd.C_N, v_rec.C_N); 
        							v_rec.appr_stat_dsc		:= NVL(pi_upd.appr_stat_dsc, v_rec.appr_stat_dsc); 
        							v_rec.ACCT_NME			:= NVL(pi_upd.ACCT_NME, v_rec.ACCT_NME); 
        							v_rec.ACCT_BAL			:= NVL(v_rec.ACCT_BAL, v_rec.ACCT_BAL);  
        							v_rec.CUS_K				:= NVL(pi_upd.CUS_K, v_rec.CUS_K);  
        							v_rec.ACCT_TYP			:= NVL(pi_upd.ACCT_TYP, v_rec.ACCT_TYP); 
        							v_rec.BVN           	:= NVL(pi_upd.BVN, v_rec.BVN);
        							v_rec.BLOCK_ACCT		:= NVL(pi_upd.BLOCK_ACCT, v_rec.BLOCK_ACCT);
        							v_rec.DATE_OPENED	    := NVL(pi_upd.DATE_OPENED, v_rec.DATE_OPENED); 
        					----  
        							update ACCOUNTS  
        							set row = v_rec  
        							where ROW_KEY = pi_upd.ROW_KEY;  
        							commit;  
        							dbms_output.put_line('record updated successfully'); 
                                end if; 
                            else 
                                raise_application_error(-20001,'This record was earlier modified by another user, kindly refresh to proceed.'); 
                            end if; 
						else   
							dbms_output.put_line('unique index violated');  
						end if;  
			else  
				dbms_output.put_line('record not found');  
		end if;  
		commit;  
	end PR_UPD_ACC;  
    --  
    PROCEDURE PR_DELETE (pi_key IN ACCOUNTS.ROW_KEY%TYPE, pi_c_n IN ACCOUNTS.C_N%TYPE) IS  
    BEGIN 
        IF fn_same_cn (pi_key => pi_key, pi_cn => pi_c_n) THEN 
            DELETE FROM ACCOUNTS  
		    WHERE  ACCOUNTS.ROW_KEY = pi_key;  
		    commit; 
        END IF; 
    END PR_DELETE;  
	--  
    PROCEDURE PR_APPROVE (pi_key IN ACCOUNTS.ROW_KEY%TYPE, pi_c_n IN ACCOUNTS.C_N%TYPE) IS  
    BEGIN 
        IF fn_same_cn (pi_key => pi_key, pi_cn => pi_c_n) THEN 
            UPDATE ACCOUNTS 
            SET    appr_stat_dm  = 1, 
                   appr_stat_dsc = 'Approve',
                   acct_id       = ACCT_NO_SEQCE.NEXTVAL
		    WHERE  ACCOUNTS.ROW_KEY = pi_key;  
		    commit; 
        END IF; 
    END PR_APPROVE; 
--  
	FUNCTION  fn_acct (pi_rec IN NUMBER) RETURN ACCOUNTS%ROWTYPE IS  
		c_number ACCOUNTS%ROWTYPE;  
		cursor cur1 IS  
		SELECT *  
			FROM ACCOUNTS  
			WHERE ROW_KEY = pi_rec;  
		BEGIN  
		OPEN cur1;  
			FETCH cur1 INTO c_number;  
			IF cur1%notfound THEN  
				NULL;  
			END IF;  
		CLOSE cur1;  
		RETURN c_number;  
	END fn_acct;  
--  
    FUNCTION fn_get_random RETURN VARCHAR2 IS 
		V_rec VARCHAR2(20);  
        CURSOR c_rec IS 
        select translate(dbms_random.string('a', 8), 'abcXYZ', '1234567890')  
        from dual; 
    BEGIN  
		OPEN  c_rec;  
		FETCH c_rec INTO V_rec; 
		CLOSE c_rec;  
	RETURN V_rec;  
	END fn_get_random; 
--
    FUNCTION fn_get_random_num RETURN VARCHAR2 IS 
		V_rec VARCHAR2(20);  
        CURSOR c_rec IS 
        select translate(dbms_random.string('a', 8), 'abcXYZ', '1234567890')  
        from dual; 
    BEGIN  
		OPEN  c_rec;  
		FETCH c_rec INTO V_rec; 
		CLOSE c_rec;  
	RETURN V_rec;  
	END fn_get_random_num; 


    FUNCTION fn_get_num RETURN VARCHAR2 IS 
		V_rec VARCHAR2(20);  
        CURSOR c_rec IS 
        select translate(dbms_random.string('a', 8), 'abcXYZ', '1234567890')  
        from dual; 
    BEGIN  
		OPEN  c_rec;  
		FETCH c_rec INTO V_rec; 
		CLOSE c_rec;  
	RETURN V_rec;  
	END fn_get_num; 
--  
END PK_CUS_ACCOUNTS;
