#!/usr/bin/env ruby

# Script para corrigir o Gemfile
content = File.read('Gemfile')

# Substituir a linha problemática
content.gsub!(/ruby \.3\.4\.4\./, 'ruby " 3.4.4\')

#
