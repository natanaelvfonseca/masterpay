-- Master Pay database bootstrap.
-- Execute with a PostgreSQL role that has CREATEDB permission:
-- psql "postgresql://USER:PASSWORD@HOST:PORT/postgres" -f database/init.sql

select 'create database "master-pay"'
where not exists (select from pg_database where datname = 'master-pay')\gexec

\connect "master-pay"

create extension if not exists pgcrypto;

create table if not exists masterpay_classes (
  id uuid primary key default gen_random_uuid(),
  course text not null,
  city text not null,
  class_date date not null,
  students_count integer not null default 0,
  expected_revenue numeric(12,2) not null default 0,
  received_revenue numeric(12,2) not null default 0,
  financial_status text not null default 'Atenção',
  consultant text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists masterpay_students (
  id uuid primary key default gen_random_uuid(),
  class_id uuid references masterpay_classes(id) on delete set null,
  full_name text not null,
  whatsapp text not null,
  course text not null,
  city text not null,
  class_date date not null,
  total_amount numeric(12,2) not null default 0,
  paid_amount numeric(12,2) not null default 0,
  status text not null default 'Matriculado',
  risk_score integer not null default 0,
  next_action text,
  payment_promise text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists masterpay_payments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references masterpay_students(id) on delete cascade,
  amount numeric(12,2) not null,
  status text not null default 'pending',
  due_at date,
  paid_at timestamptz,
  method text,
  created_at timestamptz not null default now()
);

create table if not exists masterpay_collection_actions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid references masterpay_students(id) on delete cascade,
  queue_stage text not null,
  recommended_action text not null,
  priority integer not null default 0,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists masterpay_whatsapp_templates (
  id uuid primary key default gen_random_uuid(),
  trigger_name text not null unique,
  message text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists masterpay_risk_rules (
  id uuid primary key default gen_random_uuid(),
  rule_name text not null unique,
  points integer not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists masterpay_students_city_idx on masterpay_students(city);
create index if not exists masterpay_students_status_idx on masterpay_students(status);
create index if not exists masterpay_students_risk_idx on masterpay_students(risk_score desc);
create index if not exists masterpay_classes_date_idx on masterpay_classes(class_date);

insert into masterpay_classes (course, city, class_date, students_count, expected_revenue, received_revenue, financial_status, consultant) values
('Operador de Máquinas Pesadas', 'Belo Horizonte/MG', '2026-08-15', 31, 74200, 46004, 'Atenção', 'Mariana Costa'),
('Inseminação Artificial em Bovinos', 'Juína/MT', '2026-08-02', 24, 57528, 50112, 'Saudável', 'Rafael Nunes'),
('Operador de Colheitadeira', 'Querência/MT', '2026-07-25', 19, 45543, 23682, 'Risco', 'Bianca Rocha'),
('NR Segurança no Trabalho', 'Goiânia/GO', '2026-07-18', 28, 39144, 17615, 'Crítico', 'Lucas Almeida');

insert into masterpay_students (
  class_id,
  full_name,
  whatsapp,
  course,
  city,
  class_date,
  total_amount,
  paid_amount,
  status,
  risk_score,
  next_action,
  payment_promise
) values
((select id from masterpay_classes where city = 'Belo Horizonte/MG' limit 1), 'Ana Paula Ribeiro', '(31) 99843-2210', 'Operador de Máquinas Pesadas', 'Belo Horizonte/MG', '2026-08-15', 2397, 1200, 'Plano ativo', 34, 'Enviar segunda parcela do plano sugerido', 'Prometeu pagar R$ 300 amanhã'),
((select id from masterpay_classes where city = 'Goiânia/GO' limit 1), 'João Batista Martins', '(62) 99120-0081', 'NR Segurança no Trabalho', 'Goiânia/GO', '2026-07-18', 1398, 200, 'Atrasado crítico', 88, 'Ligar agora e renegociar entrada', 'Promessa quebrada há 2 dias'),
((select id from masterpay_classes where city = 'Querência/MT' limit 1), 'Priscila Moraes', '(66) 98441-5542', 'Operador de Colheitadeira', 'Querência/MT', '2026-07-25', 2397, 0, 'Risco de desistência', 92, 'Encaminhar para financeiro', 'Não respondeu WhatsApp'),
((select id from masterpay_classes where city = 'Juína/MT' limit 1), 'Carlos Henrique Lima', '(66) 99904-7122', 'Inseminação Artificial em Bovinos', 'Juína/MT', '2026-08-02', 2397, 2397, 'Quitado', 8, 'Enviar confirmação pré-turma', 'Pagamento confirmado'),
((select id from masterpay_classes where city = 'Belo Horizonte/MG' limit 1), 'Marta Fernanda Souza', '(31) 98720-1011', 'Operador de Máquinas Pesadas', 'Belo Horizonte/MG', '2026-08-15', 2397, 700, 'Em dia', 28, 'Lembrete amigável em 48h', 'Plano em andamento'),
((select id from masterpay_classes where city = 'Goiânia/GO' limit 1), 'Edson Pereira Alves', '(62) 98554-9021', 'NR Segurança no Trabalho', 'Goiânia/GO', '2026-07-18', 1398, 650, 'Atrasado leve', 61, 'Enviar vencimento de hoje', 'Atendeu ligação e pediu retorno');

insert into masterpay_risk_rules (rule_name, points) values
('Não pagou entrada', 30),
('Não respondeu WhatsApp', 20),
('Atrasou parcela', 20),
('Turma em menos de 7 dias', 30),
('Saldo acima de 50% em aberto', 25),
('Quebrou promessa', 35),
('Pagou parte do valor', -20),
('Confirmou presença', -10)
on conflict (rule_name) do nothing;

insert into masterpay_whatsapp_templates (trigger_name, message) values
('Boas-vindas', 'Oi, João! Seja bem-vindo à Master. Sua matrícula foi registrada com sucesso. Vou te ajudar a se organizar para chegar no dia da turma com sua vaga garantida e seu pagamento tranquilo.'),
('Plano sugerido', 'Posso dividir seu saldo em parcelas menores antes da turma. Assim você chega no curso com tudo organizado e sem pressão no final de semana.'),
('Vencimento hoje', 'Passando para lembrar que hoje é o melhor dia para avançar no seu plano Master Pay. Posso te enviar o link de pagamento agora?'),
('Pré-turma', 'Sua turma está chegando. Vamos deixar sua confirmação financeira pronta para você aproveitar o curso com tranquilidade.')
on conflict (trigger_name) do nothing;
