-- Bucket das fotos (revisão de qualidade e cadastro de caixas). O banco recriado
-- em dez/2026 não trazia o bucket, que antes tinha sido criado à mão no painel.
INSERT INTO storage.buckets (id, name, public) VALUES ('quality-photos', 'quality-photos', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "quality-photos leitura" ON storage.objects FOR SELECT USING (bucket_id = 'quality-photos');
CREATE POLICY "quality-photos envio" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'quality-photos');
CREATE POLICY "quality-photos troca" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id = 'quality-photos');
