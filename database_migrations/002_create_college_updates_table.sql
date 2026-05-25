-- Create college_updates table
CREATE TABLE IF NOT EXISTS college_updates (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    priority TEXT NOT NULL CHECK (priority IN ('low', 'medium', 'high')),
    target_role TEXT NOT NULL CHECK (target_role IN ('all', 'student', 'faculty')),
    is_pinned BOOLEAN DEFAULT FALSE,
    attachment_url TEXT,
    created_by TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_college_updates_created_at ON college_updates(created_at DESC);
CREATE INDEX idx_college_updates_is_pinned ON college_updates(is_pinned DESC);
CREATE INDEX idx_college_updates_priority ON college_updates(priority);
CREATE INDEX idx_college_updates_target_role ON college_updates(target_role);

-- Add RLS (Row Level Security) policies
ALTER TABLE college_updates ENABLE ROW LEVEL SECURITY;

-- Policy to allow all users to read college updates
CREATE POLICY "Allow read access to college updates" ON college_updates
    FOR SELECT USING (true);

-- Policy to allow authenticated users to insert college updates (admin/faculty)
CREATE POLICY "Allow insert access to college updates" ON college_updates
    FOR INSERT WITH CHECK (
        auth.role() = 'authenticated' AND 
        (created_by IS NOT NULL)
    );

-- Policy to allow creators to update their own updates
CREATE POLICY "Allow update access to own college updates" ON college_updates
    FOR UPDATE USING (
        auth.role() = 'authenticated' AND 
        created_by = auth.uid()::text
    );

-- Policy to allow creators to delete their own updates
CREATE POLICY "Allow delete access to own college updates" ON college_updates
    FOR DELETE USING (
        auth.role() = 'authenticated' AND 
        created_by = auth.uid()::text
    );

-- Grant necessary permissions
GRANT SELECT ON college_updates TO authenticated;
GRANT SELECT ON college_updates TO anon;
GRANT INSERT, UPDATE, DELETE ON college_updates TO authenticated;
