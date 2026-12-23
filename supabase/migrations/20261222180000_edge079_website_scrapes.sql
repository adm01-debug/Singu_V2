-- EDGE-079: a edge firecrawl-scrape coletava a pagina e devolvia o conteudo sem
-- gravar nada, entao o botao "Dados coletados do site" (AIActionsPanel ->
-- useEdgeFunctionActions.firecrawlScrape) mostrava toast de sucesso sem deixar
-- rastro. Faltavam as tabelas de destino. Espelha social_profiles: uma linha por
-- (alvo, url), reescrita a cada nova coleta.

CREATE TABLE IF NOT EXISTS public.website_scrapes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contact_id UUID NOT NULL REFERENCES public.contacts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  url TEXT NOT NULL,
  title TEXT,
  description TEXT,
  status_code INTEGER,
  markdown TEXT,
  metadata JSONB,
  last_scraped_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_website_scrapes_contact_url ON public.website_scrapes(contact_id, url);
CREATE INDEX IF NOT EXISTS idx_website_scrapes_contact ON public.website_scrapes(contact_id);

-- companies existe no schema; a FK e criada so se a tabela estiver presente para
-- nao quebrar ambientes onde ela ainda nao foi criada.
CREATE TABLE IF NOT EXISTS public.company_website_scrapes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  company_id UUID NOT NULL,
  user_id UUID NOT NULL,
  url TEXT NOT NULL,
  title TEXT,
  description TEXT,
  status_code INTEGER,
  markdown TEXT,
  metadata JSONB,
  last_scraped_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_company_website_scrapes_company_url ON public.company_website_scrapes(company_id, url);
CREATE INDEX IF NOT EXISTS idx_company_website_scrapes_company ON public.company_website_scrapes(company_id);

DO $$
BEGIN
  IF to_regclass('public.companies') IS NOT NULL THEN
    ALTER TABLE public.company_website_scrapes
      DROP CONSTRAINT IF EXISTS company_website_scrapes_company_id_fkey;
    ALTER TABLE public.company_website_scrapes
      ADD CONSTRAINT company_website_scrapes_company_id_fkey
      FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
  END IF;
END $$;

ALTER TABLE public.website_scrapes         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_website_scrapes ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.website_scrapes         TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.company_website_scrapes TO authenticated;
GRANT ALL ON public.website_scrapes         TO service_role;
GRANT ALL ON public.company_website_scrapes TO service_role;

DROP POLICY IF EXISTS "website_scrapes_owner" ON public.website_scrapes;
CREATE POLICY "website_scrapes_owner" ON public.website_scrapes
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "company_website_scrapes_owner" ON public.company_website_scrapes;
CREATE POLICY "company_website_scrapes_owner" ON public.company_website_scrapes
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP TRIGGER IF EXISTS trg_website_scrapes_updated_at ON public.website_scrapes;
CREATE TRIGGER trg_website_scrapes_updated_at
  BEFORE UPDATE ON public.website_scrapes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS trg_company_website_scrapes_updated_at ON public.company_website_scrapes;
CREATE TRIGGER trg_company_website_scrapes_updated_at
  BEFORE UPDATE ON public.company_website_scrapes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

COMMENT ON TABLE public.website_scrapes IS
  'Conteudo coletado pelo firecrawl-scrape para um contato (EDGE-079). Uma linha por (contato, url).';
COMMENT ON TABLE public.company_website_scrapes IS
  'Conteudo coletado pelo firecrawl-scrape para uma empresa (EDGE-079). Uma linha por (empresa, url).';
