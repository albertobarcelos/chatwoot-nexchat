import re

# Ler o arquivo Gemfile
with open('Gemfile', 'r') as f:
    content = f.read()

# Substituir a linha problemática
content = re.sub(r'ruby \.3\.4\.4\.', 'ruby " 3.0.2\',
