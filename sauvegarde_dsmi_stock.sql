--
-- PostgreSQL database dump
--

\restrict eJTuJI07Jrlqm0VJF3yi1OucOpHCMt0ukcv6SvDeSeXssx5qQh6px2aosXg3pTn

-- Dumped from database version 16.16
-- Dumped by pg_dump version 16.16

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: clients; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.clients (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code_client character varying(40),
    name character varying(200) NOT NULL,
    city character varying(120) NOT NULL,
    ice character varying(60),
    email character varying(160),
    phone character varying(40),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.clients OWNER TO dsmi;

--
-- Name: delivery_note_lines; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.delivery_note_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    delivery_note_id uuid NOT NULL,
    item_id uuid,
    item_name character varying(200) NOT NULL,
    item_sku character varying(60),
    qty integer NOT NULL,
    unit_price numeric(12,2) DEFAULT 0 NOT NULL,
    CONSTRAINT delivery_note_lines_qty_check CHECK ((qty > 0))
);


ALTER TABLE public.delivery_note_lines OWNER TO dsmi;

--
-- Name: delivery_notes; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.delivery_notes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code character varying(60) NOT NULL,
    client_id uuid,
    client_name character varying(200) NOT NULL,
    ref_facture character varying(80),
    bc_num character varying(80),
    notes text,
    expected_date date NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    payment_status character varying(20) DEFAULT 'unpaid'::character varying NOT NULL,
    payment_method character varying(30),
    due_date date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT delivery_notes_payment_status_check CHECK (((payment_status)::text = ANY ((ARRAY['unpaid'::character varying, 'paid'::character varying])::text[]))),
    CONSTRAINT delivery_notes_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'received'::character varying])::text[])))
);


ALTER TABLE public.delivery_notes OWNER TO dsmi;

--
-- Name: document_counters; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.document_counters (
    document_type character varying(20) NOT NULL,
    document_year integer NOT NULL,
    last_number bigint DEFAULT 0 NOT NULL,
    CONSTRAINT document_counters_last_number_check CHECK ((last_number >= 0))
);


ALTER TABLE public.document_counters OWNER TO dsmi;

--
-- Name: items; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    sku character varying(60) NOT NULL,
    name character varying(200) NOT NULL,
    category character varying(80) NOT NULL,
    qty integer DEFAULT 0 NOT NULL,
    min_qty integer DEFAULT 3 NOT NULL,
    cost_price numeric(12,2) DEFAULT 0 NOT NULL,
    unit_price numeric(12,2) DEFAULT 0 NOT NULL,
    serial_number character varying(120),
    condition character varying(40) DEFAULT 'Neuf'::character varying NOT NULL,
    warranty_end date,
    location character varying(160) NOT NULL,
    supplier_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    description text,
    CONSTRAINT items_cost_price_check CHECK ((cost_price >= (0)::numeric)),
    CONSTRAINT items_min_qty_check CHECK ((min_qty >= 0)),
    CONSTRAINT items_qty_check CHECK ((qty >= 0)),
    CONSTRAINT items_unit_price_check CHECK ((unit_price >= (0)::numeric))
);


ALTER TABLE public.items OWNER TO dsmi;

--
-- Name: movements; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.movements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    item_id uuid NOT NULL,
    type character varying(10) NOT NULL,
    qty integer NOT NULL,
    assigned_to character varying(160),
    reason text NOT NULL,
    operator_name character varying(120) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT movements_qty_check CHECK ((qty > 0)),
    CONSTRAINT movements_type_check CHECK (((type)::text = ANY ((ARRAY['in'::character varying, 'out'::character varying, 'adj'::character varying])::text[])))
);


ALTER TABLE public.movements OWNER TO dsmi;

--
-- Name: quote_lines; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.quote_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    quote_id uuid NOT NULL,
    item_id uuid,
    item_name character varying(200) NOT NULL,
    item_sku character varying(60),
    qty integer NOT NULL,
    unit_price numeric(12,2) DEFAULT 0 NOT NULL,
    discount numeric(5,2) DEFAULT 0 NOT NULL,
    CONSTRAINT quote_lines_qty_check CHECK ((qty > 0))
);


ALTER TABLE public.quote_lines OWNER TO dsmi;

--
-- Name: quotes; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.quotes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code character varying(60) NOT NULL,
    client_id uuid,
    client_name character varying(200) NOT NULL,
    valid_until date NOT NULL,
    notes text,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT quotes_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'accepted'::character varying, 'refused'::character varying])::text[])))
);


ALTER TABLE public.quotes OWNER TO dsmi;

--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.suppliers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(160) NOT NULL,
    category character varying(120) NOT NULL,
    lead_time_days integer DEFAULT 3 NOT NULL,
    email character varying(160) NOT NULL,
    phone character varying(40) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT suppliers_lead_time_days_check CHECK ((lead_time_days >= 1))
);


ALTER TABLE public.suppliers OWNER TO dsmi;

--
-- Name: users; Type: TABLE; Schema: public; Owner: dsmi
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    full_name character varying(120) NOT NULL,
    email character varying(160) NOT NULL,
    password_hash text NOT NULL,
    role character varying(20) DEFAULT 'employe'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['admin'::character varying, 'employe'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO dsmi;

--
-- Data for Name: clients; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.clients (id, code_client, name, city, ice, email, phone, created_at) FROM stdin;
3cfe8a0e-af1c-4558-9c12-b3c498990cbe	G189	OCP Maintenance Solutions	Mohammedia	001524890000012	achats@ocp-ms.ma	+212 523 31 45 00	2026-11-29 11:38:07.043001+00
6870b477-7896-4d46-874a-d646ec9707c1	G190	Maroc Telecom Pro	Casablanca	001487520000088	logistique@iam-pro.ma	+212 522 98 11 20	2026-11-29 11:38:07.043001+00
5f329c74-a2ce-4484-a8ac-a794535df66f	G191	Sothema Industrie	Bouskoura	001632100000034	parc-it@sothema.ma	+212 522 43 70 15	2026-11-29 11:38:07.043001+00
afe7fdda-48e7-4693-b9b4-ee66206edc1e	G192	LogiPort Casablanca	Casablanca	001904320000061	exploitation@logiport.ma	+212 522 75 62 40	2026-11-29 11:38:07.043001+00
e82d74dd-380d-46f2-b18d-97f3f0f57c44	G189	Faculté des Sciences Juridiques, Économiques et Sociales de Mohammedia	MOHAMMEDIA		contact@fsjesm.ma	+212 523314682	2026-12-01 09:02:22.571819+00
\.


--
-- Data for Name: delivery_note_lines; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.delivery_note_lines (id, delivery_note_id, item_id, item_name, item_sku, qty, unit_price) FROM stdin;
da0f7161-9892-48de-bad4-547930eb58cd	614b2d5f-244f-4fa3-8b26-2d434438acdd	a6c49b6e-13bd-4a19-94d0-d95ff4a924b1	[R5F208M100] Evolis Primacy 2 R5F208M100 Ribbon YMCKO 300 Images Color	MAT-005	10	840.00
\.


--
-- Data for Name: delivery_notes; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.delivery_notes (id, code, client_id, client_name, ref_facture, bc_num, notes, expected_date, status, payment_status, payment_method, due_date, created_at) FROM stdin;
614b2d5f-244f-4fa3-8b26-2d434438acdd	BL-2026-121	e82d74dd-380d-46f2-b18d-97f3f0f57c44	Faculté des Sciences Juridiques, Économiques et Sociales de Mohammedia	\N	\N	Issu du devis DEV-2026-042	2026-12-02	received	unpaid	Virement	2026-12-31	2026-12-01 09:09:57.126229+00
\.


--
-- Data for Name: document_counters; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.document_counters (document_type, document_year, last_number) FROM stdin;
\.


--
-- Data for Name: items; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.items (id, sku, name, category, qty, min_qty, cost_price, unit_price, serial_number, condition, warranty_end, location, supplier_id, created_at, updated_at, description) FROM stdin;
4f41397a-65a2-4d3d-8cbe-e80476bfdb8f	MAT-001	LAPTOP HP G18	Informatique	15	2	6000.00	7500.00	SN-DSMI-2026-8354	Neuf	\N	magasin	20ca1699-244e-47da-be07-884be4aca753	2026-11-29 15:16:10.196413+00	2026-11-29 15:16:10.196413+00	\N
f2cd9476-2161-4593-9ec6-5d3eb27d75e1	MAT-002	CABLE reseau 6A	Réseau	1	2	35000.00	48000.00	SN-DSMI-2026-7362	Neuf	\N	magasin	\N	2026-11-29 15:17:53.457145+00	2026-11-29 15:17:53.457145+00	\N
982a2045-dd4c-47a3-add9-bce54d401064	MAT-004	DELL 9420	Informatique	20	2	6000.00	7800.00	SN-DSMI-2026-5004	Bon état	\N	magasin	\N	2026-11-29 15:19:33.725482+00	2026-11-29 15:19:33.725482+00	\N
84d3ee8e-b464-4e30-a6fb-41ef990725fc	MAT-003	retour fibre	Informatique	17	2	500.00	450.00	SN-DSMI-2026-2477	Neuf	\N	??	20ca1699-244e-47da-be07-884be4aca753	2026-11-29 15:19:07.711646+00	2026-11-29 15:20:06.787235+00	\N
a6c49b6e-13bd-4a19-94d0-d95ff4a924b1	MAT-005	[R5F208M100] Evolis Primacy 2 R5F208M100 Ribbon YMCKO 300 Images Color	Informatique	0	2	700.00	840.00	SN-DSMI-2026-7920	Neuf	\N	magasin	\N	2026-12-01 09:06:22.017122+00	2026-12-01 09:26:17.919497+00	[R5F208M100] Evolis Primacy 2 R5F208M100 Ribbon YMCKO 300\nImages Color
c02ca284-13aa-41ed-bddf-46354c91d130	MAT-006	Pc	Informatique	10	2	3400.00	4500.00	SN-DSMI-2026-8163	Neuf	\N	Magasin	\N	2026-12-01 11:15:10.786431+00	2026-12-01 11:15:38.612845+00	Ph portable HP I5 11th 16gb Ram et 512ss nvme
67f4b34a-d5ba-46d9-96ea-d263552a1b30	MAT-008	pc bureau	Informatique	4	2	4500.00	5000.00	SN-DSMI-2026-7569	Neuf	\N	Magasin	\N	2026-12-02 09:43:54.474522+00	2026-12-02 09:43:54.474522+00	pc bureau 256 ssd
8e8082df-b14f-43e2-971f-86c3f6849238	MAT-007	hp elitebook x2	Informatique	1	2	2200.00	2400.00	SN-DSMI-2026-1214	Neuf	\N	magasin	\N	2026-12-02 09:34:46.405532+00	2026-12-02 09:48:40.444155+00	hp elitebook x2 detachable i5 7th genration 256gb et 8gb f RAM
f30f47c9-8408-46a9-ae1d-53490ca26596	MAT-009	Euro Toner	Informatique	15	2	800.00	950.00	SN-DSMI-2026-2739	Neuf	\N	Magasin	20ca1699-244e-47da-be07-884be4aca753	2026-12-02 10:04:32.479957+00	2026-12-02 10:04:32.479957+00	euro tonner 12Z
\.


--
-- Data for Name: movements; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.movements (id, item_id, type, qty, assigned_to, reason, operator_name, created_at) FROM stdin;
84b59edd-8afd-4d64-a8a9-f25dec846a73	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:19:49.343379+00
5acb41fe-8d17-479f-9f53-152cc8771eb4	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:19:50.644388+00
ea05f3d8-c343-4c4f-afcf-4739a28680b4	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:19:57.01366+00
62f0a6a2-aed1-4cde-aa2f-bc3df673094e	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:19:57.772067+00
a31722be-ca46-4038-86ab-08adea277ab0	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:19:58.603249+00
198caad8-f943-4706-ad9d-20832a220a1e	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:20:05.28748+00
473c7843-1a60-4cec-9dbd-9d2ed303278e	84d3ee8e-b464-4e30-a6fb-41ef990725fc	in	1	??	Entrée rapide manuelle	Anas D.	2026-11-29 15:20:06.787235+00
3350135b-31d2-4d55-9705-995eae95bdfd	a6c49b6e-13bd-4a19-94d0-d95ff4a924b1	in	10	magasin	Stock initial à la création	Anas D.	2026-12-01 09:06:22.017122+00
c6d66dcb-9903-4688-837c-af4e123f07da	a6c49b6e-13bd-4a19-94d0-d95ff4a924b1	out	10	Faculté des Sciences Juridiques, Économiques et Sociales de Mohammedia	Livraison BL-2026-121	Anas D.	2026-12-01 09:10:31.383829+00
a05665fb-4efc-4cbc-b3ee-f5909ddd5821	c02ca284-13aa-41ed-bddf-46354c91d130	in	10	Magasin	Stock initial à la création	Anas D.	2026-12-01 11:15:10.786431+00
7e119381-9a39-48c8-b4c7-d345edcef1e0	8e8082df-b14f-43e2-971f-86c3f6849238	in	1	magasin	Stock initial à la création	Anas D.	2026-12-02 09:34:46.405532+00
1c61f4f7-dbc3-4185-99ee-92f04127982a	67f4b34a-d5ba-46d9-96ea-d263552a1b30	in	4	Magasin	Stock initial à la création	Anas D.	2026-12-02 09:43:54.474522+00
5c536abc-b67f-47d2-8865-23ac8b503378	f30f47c9-8408-46a9-ae1d-53490ca26596	in	15	Magasin	Stock initial à la création	Anas D.	2026-12-02 10:04:32.479957+00
\.


--
-- Data for Name: quote_lines; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.quote_lines (id, quote_id, item_id, item_name, item_sku, qty, unit_price, discount) FROM stdin;
63557e32-169c-499b-b580-76b72c76e108	309e3341-32c9-41cf-9c87-e69ff200cdfe	a6c49b6e-13bd-4a19-94d0-d95ff4a924b1	[R5F208M100] Evolis Primacy 2 R5F208M100 Ribbon YMCKO 300 Images Color	MAT-005	10	840.00	0.00
c7b3f39d-3939-4a90-b07f-31233a2431b1	0b8e434c-11ae-4fb8-a1e2-21c63333ca91	f30f47c9-8408-46a9-ae1d-53490ca26596	Euro Toner	MAT-009	4	950.00	0.00
\.


--
-- Data for Name: quotes; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.quotes (id, code, client_id, client_name, valid_until, notes, status, created_at) FROM stdin;
309e3341-32c9-41cf-9c87-e69ff200cdfe	DEV-2026-042	e82d74dd-380d-46f2-b18d-97f3f0f57c44	Faculté des Sciences Juridiques, Économiques et Sociales de Mohammedia	2026-12-16		accepted	2026-12-01 09:08:19.526587+00
0b8e434c-11ae-4fb8-a1e2-21c63333ca91	DEV-2026-100000	5f329c74-a2ce-4484-a8ac-a794535df66f	Sothema Industrie	2026-12-17		pending	2026-12-02 10:04:59.404372+00
\.


--
-- Data for Name: suppliers; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.suppliers (id, name, category, lead_time_days, email, phone, created_at) FROM stdin;
c12f7113-26c3-4fd0-9613-77fda14345f5	TechDistri Maroc	Informatique	2	commandes@techdistri.ma	+212 522 48 12 90	2026-11-29 11:38:07.039721+00
20ca1699-244e-47da-be07-884be4aca753	Atlas Réseaux	Réseau & Télécom	4	pro@atlasreseaux.ma	+212 522 31 74 10	2026-11-29 11:38:07.039721+00
c47d3ebc-686b-4270-a991-69dbe2ce5948	ProOutillage Services	Outillage industriel	3	ventes@prooutillage.ma	+212 523 32 19 45	2026-11-29 11:38:07.039721+00
299cb210-f5fd-4021-8c93-c5f58db1fddb	ÉlectroPro Casa	Électronique & Énergie	5	b2b@electropro.ma	+212 522 65 88 21	2026-11-29 11:38:07.039721+00
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: dsmi
--

COPY public.users (id, full_name, email, password_hash, role, created_at) FROM stdin;
71247278-9ed4-4408-8d30-486a3326141f	Anas D.	admin@dsmi.ma	$2a$10$D3ssaUFH86bJTXklHJu9v.LXTsAmaxbg0HhYiEaWaMhG3cOGv7dT2	admin	2026-11-29 11:38:16.94007+00
7895334d-745a-41e3-8f1e-a08c851709f2	Karim B.	employe@dsmi.ma	$2a$10$pULStEfHB9Bj2hYlpOmzdejMjlvYgGWUqvpd31D4tMn314WSe5GhC	employe	2026-11-29 11:38:16.94007+00
cf679f11-a9c9-4ddb-9c2d-7d79d8a9a532	mikhoo	med.amine@dsmi.ma	$2a$10$PW5Hx0.0b5OhpYK1EFTgzu8QZf7V6/EYdv3Mk7hlxrvItuMN9j8uW	employe	2026-12-01 11:03:13.541832+00
\.


--
-- Name: clients clients_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT clients_pkey PRIMARY KEY (id);


--
-- Name: delivery_note_lines delivery_note_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_note_lines
    ADD CONSTRAINT delivery_note_lines_pkey PRIMARY KEY (id);


--
-- Name: delivery_notes delivery_notes_code_key; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_notes
    ADD CONSTRAINT delivery_notes_code_key UNIQUE (code);


--
-- Name: delivery_notes delivery_notes_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_notes
    ADD CONSTRAINT delivery_notes_pkey PRIMARY KEY (id);


--
-- Name: document_counters document_counters_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.document_counters
    ADD CONSTRAINT document_counters_pkey PRIMARY KEY (document_type, document_year);


--
-- Name: items items_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT items_pkey PRIMARY KEY (id);


--
-- Name: items items_sku_key; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT items_sku_key UNIQUE (sku);


--
-- Name: movements movements_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.movements
    ADD CONSTRAINT movements_pkey PRIMARY KEY (id);


--
-- Name: quote_lines quote_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quote_lines
    ADD CONSTRAINT quote_lines_pkey PRIMARY KEY (id);


--
-- Name: quotes quotes_code_key; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT quotes_code_key UNIQUE (code);


--
-- Name: quotes quotes_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT quotes_pkey PRIMARY KEY (id);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_dn_status; Type: INDEX; Schema: public; Owner: dsmi
--

CREATE INDEX idx_dn_status ON public.delivery_notes USING btree (status, payment_status);


--
-- Name: idx_items_sku; Type: INDEX; Schema: public; Owner: dsmi
--

CREATE INDEX idx_items_sku ON public.items USING btree (sku);


--
-- Name: idx_movements_item; Type: INDEX; Schema: public; Owner: dsmi
--

CREATE INDEX idx_movements_item ON public.movements USING btree (item_id);


--
-- Name: delivery_note_lines delivery_note_lines_delivery_note_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_note_lines
    ADD CONSTRAINT delivery_note_lines_delivery_note_id_fkey FOREIGN KEY (delivery_note_id) REFERENCES public.delivery_notes(id) ON DELETE CASCADE;


--
-- Name: delivery_note_lines delivery_note_lines_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_note_lines
    ADD CONSTRAINT delivery_note_lines_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE SET NULL;


--
-- Name: delivery_notes delivery_notes_client_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.delivery_notes
    ADD CONSTRAINT delivery_notes_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.clients(id) ON DELETE SET NULL;


--
-- Name: items items_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT items_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE SET NULL;


--
-- Name: movements movements_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.movements
    ADD CONSTRAINT movements_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE CASCADE;


--
-- Name: quote_lines quote_lines_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quote_lines
    ADD CONSTRAINT quote_lines_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE SET NULL;


--
-- Name: quote_lines quote_lines_quote_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quote_lines
    ADD CONSTRAINT quote_lines_quote_id_fkey FOREIGN KEY (quote_id) REFERENCES public.quotes(id) ON DELETE CASCADE;


--
-- Name: quotes quotes_client_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: dsmi
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT quotes_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.clients(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict eJTuJI07Jrlqm0VJF3yi1OucOpHCMt0ukcv6SvDeSeXssx5qQh6px2aosXg3pTn

